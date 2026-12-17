import Foundation
import RudolstadtCore
import OSLog
import SwiftUI

extension StringProtocol {
    func nilIfEmpty() -> Self? { isEmpty ? nil : self }
}

@MainActor
final class DataStore: ObservableObject {
    private let generation = RefreshGeneration()
    private var initialCacheRestored = false
    private var launchLoaded = false
    private var activeRefresh = false
    private var lastActive: Date?
    private var cacheWasDeleted = false

    @Published var festivalData: LoadingEntity<FestivalData> = .loading {
        didSet {
            onWatchSnapshotInputsChange?()
        }
    }
    var loadedFestivalData: FestivalData? {
        if case .success(let data) = festivalData { return data }
        return nil
    }
    var festivalDataProvenance: FestivalDataProvenance? { loadedFestivalData?.provenance }
    var festivalDataLastDownloadDate: Date? {
        cacheWasDeleted ? nil : festivalDataProvenance?.dataUpdatedAt
    }
    var isUsingBundledFestivalDataBackup: Bool { festivalDataProvenance?.source == .bundledBackup }
    @Published private(set) var festivalDataFallbackStatus: FestivalDataFallbackStatus?
    let newsStore: NewsStore
    let recommendationStore: RecommendationStore
    let edition: FestivalEdition
    let adapter: any FestivalAdapter
    let festivalProfileStore: FestivalProfileStore
    nonisolated static let year = FestivalConfiguration.year
    var onWatchSnapshotInputsChange: (() -> Void)?
    private var downloadTask: Task<FestivalData, Error>?

    var metadata: FestivalMetadata { adapter.metadata }
    var features: FestivalFeatures { loadedFestivalData?.features ?? FestivalFeatures() }
    var hasNews: Bool { newsStore.isSupported }
    var automaticPlanning: FeatureAvailability<ProgramDistanceCatalog> { features.automaticPlanning }
    var isFestivalDataCacheStale: Bool {
        guard let source = festivalDataProvenance?.source else { return true }
        return source == .staleCache || source == .bundledBackup
    }

    init(festivalProfileStore: FestivalProfileStore? = nil, userSettings: UserSettings? = nil,
        newsService: NewsService? = nil, recommendationService: RecommendationProviding? = nil,
        edition: FestivalEdition = .current, festivalAdapter: (any FestivalAdapter)? = nil,
         loadInitialData: Bool = true) {
        let resolvedAdapter: any FestivalAdapter
        if let festivalAdapter { resolvedAdapter = festivalAdapter }
        else if let registered = FestivalRegistry.catalog.adapter(for: edition.identity) { resolvedAdapter = registered }
        else { preconditionFailure("Unregistered festival") }
        let resolvedEdition = FestivalEdition(metadata: resolvedAdapter.metadata)
        self.edition = resolvedEdition
        self.adapter = resolvedAdapter
        if let festivalProfileStore { self.festivalProfileStore = festivalProfileStore }
        else {
            self.festivalProfileStore = FestivalRegistry.makeProfileStore(
                metadata: resolvedAdapter.metadata, defaults: userSettings?.userDefaults ?? .standard)
        }
        let declared = resolvedAdapter.metadata.userDataPolicy
        precondition(declared.savedEvents != .readOnly || self.festivalProfileStore.userDataPolicy.savedEvents != .editable)
        precondition(declared.artistRatings != .readOnly || self.festivalProfileStore.userDataPolicy.artistRatings != .editable)
        precondition(declared.artistNotes != .readOnly || self.festivalProfileStore.userDataPolicy.artistNotes != .editable)
        self.newsStore = NewsStore(service: newsService ?? resolvedAdapter.services.news)
        recommendationStore = RecommendationStore(service: recommendationService ?? RecommendationService())
        if loadInitialData {
            if ScreenshotRuntime.isEnabled { loadBundledScreenshotData() }
            else {
                do {
                    if let cached = try resolvedAdapter.loadInitialCachedProgram() {
                        try install(cached)
                        initialCacheRestored = true
                        lastActive = .now
                    }
                } catch {
                    AppLog.data.error(
                        "Cannot restore initial program cache: \(error.localizedDescription)")
                }
                newsStore.loadCachedNewsIfAvailable()
            }
        }
    }

    static func makeDefaultDataLoader() -> DataLoader {
        do {
            return DataLoader(cacheURL: try FileManager.default.url(for: .cachesDirectory,
                    in: .userDomainMask, appropriateFor: nil, create: true))
        } catch { preconditionFailure("Cannot resolve cache directory: \(error)") }
    }

    deinit {
        downloadTask?.cancel()
    }

    func loadOrRefreshFestivalData(now: Date = .now) async {
        let token = generation.begin()
        await loadProgram(token: token)
        guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
        await refreshRecommendations(now: now)
    }

    private func loadProgram(token: Int64) async {
        downloadTask?.cancel()
        var cached: FestivalData?
        do {
            cached = try await adapter.loadCachedProgram()
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            if let cached { try install(cached) }
        } catch {
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            cached = nil
        }
        if cached?.provenance?.source == .cache { return }
        if adapter.loadingStrategy == .bundledOnly {
            let loaded = await loadBundle(token: token)
            if !loaded, !Task.isCancelled, generation.isCurrent(token: token), loadedFestivalData == nil {
                festivalData = .failure(.couldNotLoadFromFile)
            }
            return
        }
        let adapter = self.adapter
        let task = Task { try await adapter.refresh() }
        downloadTask = task
        defer { if generation.isCurrent(token: token) { downloadTask = nil } }
        do {
            let data = try await withTaskCancellationHandler { try await task.value }
                onCancel: { task.cancel() }
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            try install(data)
        } catch {
            guard !Task.isCancelled, generation.isCurrent(token: token), !(error is CancellationError) else { return }
            let providerError = error as? FestivalDataProviderError
            if loadedFestivalData == nil { _ = await loadBundle(token: token) }
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            if var data = loadedFestivalData {
                let checkedAt = Date.now
                if let provenance = data.provenance {
                    data.provenance = FestivalDataProvenance(source: provenance.source,
                        dataUpdatedAt: provenance.dataUpdatedAt, refreshCheckedAt: checkedAt,
                        omittedRecordCount: provenance.omittedRecordCount)
                }
                festivalData = .success(data)
                if data.provenance?.source == .staleCache || data.provenance?.source == .bundledBackup {
                    festivalDataFallbackStatus = FestivalDataFallbackStatus(
                        source: data.provenance?.source == .bundledBackup ? .bundledBackup : .staleCache,
                        failure: providerError?.failure ?? FestivalDataDownloadFailure(
                            owner: error is URLError ? .connection : .unknown),
                        checkedAt: checkedAt)
                }
            } else {
                festivalData = .failure(providerError?.reason ?? .apiNotResponding)
            }
        }
    }

    private func loadBundle(token: Int64) async -> Bool {
        do {
            guard let data = try await adapter.loadBundledProgram(),
                !Task.isCancelled, generation.isCurrent(token: token) else { return false }
            try install(data)
            return true
        } catch { return false }
    }

    func install(_ input: FestivalData) throws {
        let data = try input.prepared(using: metadata)
        recommendationStore.invalidate()
        festivalDataFallbackStatus = nil
        cacheWasDeleted = false
        festivalData = .success(data)
    }

    func deleteCachedFestivalData() async -> Bool {
        let token = generation.begin()
        downloadTask?.cancel()
        downloadTask = nil
        do {
            try await adapter.deleteCache()
            guard generation.isCurrent(token: token) else { return true }
            initialCacheRestored = false
            objectWillChange.send()
            cacheWasDeleted = true
            return true
        } catch {
            AppLog.data.error("Cannot delete festival cache: \(error.localizedDescription)")
            return false
        }
    }

    func refreshRecommendations(now: Date = .now) async {
        await recommendationStore.refresh(data: loadedFestivalData, profile: festivalProfileStore, now: now)
    }

    func refreshOnAppActive(now: Date = .now) async {
        guard !activeRefresh else { return }
        activeRefresh = true
        defer { activeRefresh = false; lastActive = now }
        let needsProgram = loadedFestivalData == nil || (adapter.loadingStrategy == .refreshable &&
            (isFestivalDataCacheStale || now.timeIntervalSince(lastActive ?? .distantPast) >= 20))
        await refreshSchedule(reloadProgram: needsProgram, now: now)
        guard !Task.isCancelled, !ScreenshotRuntime.isEnabled else { return }
        await newsStore.refreshNewsIfNecessary()
    }

    private func refreshSchedule(reloadProgram: Bool, now: Date) async {
        if ScreenshotRuntime.isEnabled {
            await refreshRecommendations(now: ScreenshotRuntime.referenceDate)
        } else if reloadProgram {
            await loadOrRefreshFestivalData(now: now)
        } else {
            await refreshRecommendations(now: now)
        }
    }

    func loadFestivalContentForAppLaunch(now: Date = .now) async {
        if launchLoaded { await refreshOnAppActive(now: now); return }
        defer { initialCacheRestored = false; launchLoaded = loadedFestivalData != nil }
        await refreshSchedule(reloadProgram: !initialCacheRestored || isFestivalDataCacheStale, now: now)
        guard !Task.isCancelled else { return }
        newsStore.scheduleLaunchRefresh()
    }

    private func loadBundledScreenshotData() {
        do {
            guard let data = try adapter.loadScreenshotProgram(at: ScreenshotRuntime.referenceDate) else {
                throw FestivalLoadingError.unavailable
            }
            try install(data)
        } catch {
            festivalData = .failure(.couldNotLoadFromFile)
        }
        newsStore.loadBundledScreenshotData()
    }
}
