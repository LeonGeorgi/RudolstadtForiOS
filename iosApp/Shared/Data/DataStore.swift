import Foundation
import RudolstadtCore
import OSLog
import SwiftUI

extension StringProtocol { func nilIfEmpty() -> Self? { isEmpty ? nil : self } }

@MainActor final class DataStore: ObservableObject {
    private let generation = RefreshGeneration()
    private enum LaunchState { case initial, restoredCache, loaded }
    private var launchState = LaunchState.initial
    private var activeRefresh = false
    private var lastActive: Date?
    private var cacheWasDeleted = false

    @Published var festivalData: LoadingEntity<FestivalData> = .loading {
        didSet { onWatchSnapshotInputsChange?() }
    }
    var loadedFestivalData: FestivalData? {
        if case .success(let data) = festivalData { return data }
        return nil
    }
    var festivalDataProvenance: FestivalDataProvenance? { loadedFestivalData?.provenance }
    var festivalDataLastDownloadDate: Date? { cacheWasDeleted ? nil : festivalDataProvenance?.dataUpdatedAt }
    var isUsingBundledFestivalDataBackup: Bool { festivalDataProvenance?.source == .bundledBackup }
    @Published private(set) var festivalDataFallbackStatus: FestivalDataFallbackStatus?
    let newsStore: NewsStore
    let recommendationStore = RecommendationStore()
    var edition: FestivalEdition { adapter.edition }
    let adapter: any FestivalAdapter
    let festivalProfileStore: FestivalProfileStore
    nonisolated static let year = FestivalConfiguration.year
    var onWatchSnapshotInputsChange: (() -> Void)?
    private var downloadTask: Task<FestivalData, Error>?

    var metadata: FestivalMetadata { adapter.metadata }
    var features: FestivalFeatures { loadedFestivalData?.features ?? FestivalFeatures() }
    var hasNews: Bool { newsStore.isSupported }
    var supportsAutomaticPlanning: Bool { features.planning != nil }
    var isFestivalDataCacheStale: Bool {
        guard let source = festivalDataProvenance?.source else { return true }
        return source.fallback != nil
    }

    init(
        festivalProfileStore: FestivalProfileStore? = nil, userSettings: UserSettings? = nil,
        newsService: NewsService? = nil, edition: FestivalEdition = .current, loadInitialData: Bool = true
    ) {
        guard let adapter = edition.adapter else { preconditionFailure("Unregistered festival") }
        self.adapter = adapter
        self.festivalProfileStore =
            festivalProfileStore
            ?? FestivalRegistry.makeProfileStore(
                metadata: adapter.metadata, defaults: userSettings?.userDefaults ?? .standard)
        let declared = adapter.metadata.userDataPolicy
        precondition(
            declared.savedEvents != .readOnly
                || self.festivalProfileStore.userDataPolicy.savedEvents != .editable)
        precondition(
            declared.artistRatings != .readOnly
                || self.festivalProfileStore.userDataPolicy.artistRatings != .editable)
        precondition(
            declared.artistNotes != .readOnly
                || self.festivalProfileStore.userDataPolicy.artistNotes != .editable)
        self.newsStore = NewsStore(service: newsService ?? adapter.news)
        guard loadInitialData else { return }
        if ScreenshotRuntime.isEnabled {
            loadBundledScreenshotData()
            return
        }
        do {
            if let cached = try adapter.loadInitialCachedProgram() {
                try install(cached)
                launchState = .restoredCache
                lastActive = .now
            }
        } catch { AppLog.data.error("Cannot restore initial program cache: \(error.localizedDescription)") }
        newsStore.loadCachedNewsIfAvailable()
    }

    deinit { downloadTask?.cancel() }

    func loadOrRefreshFestivalData(now: Date = .now) async {
        let token = generation.begin()
        await loadProgram(token: token)
        guard isCurrent(token) else { return }
        await refreshRecommendations(now: now)
    }

    private func isCurrent(_ token: Int64) -> Bool { !Task.isCancelled && generation.isCurrent(token: token) }

    private func loadProgram(token: Int64) async {
        downloadTask?.cancel()
        guard adapter.canRefresh else {
            await loadBundle(token: token)
            if isCurrent(token), loadedFestivalData == nil { festivalData = .failure(.couldNotLoadFromFile) }
            return
        }
        do {
            if let cached = try await adapter.loadCachedProgram() {
                guard isCurrent(token) else { return }
                try install(cached)
                if cached.provenance?.source == .cache { return }
            }
        } catch {
            guard isCurrent(token) else { return }
            AppLog.data.error("Cannot restore program cache: \(error.localizedDescription)")
        }
        guard isCurrent(token) else { return }
        let adapter = self.adapter
        let task = Task { try await adapter.refresh() }
        downloadTask = task
        defer { if generation.isCurrent(token: token) { downloadTask = nil } }
        do {
            let data = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            guard isCurrent(token) else { return }
            try install(data)
        } catch {
            guard isCurrent(token), !(error is CancellationError) else { return }
            if loadedFestivalData == nil { await loadBundle(token: token) }
            guard isCurrent(token) else { return }
            reportRefreshFailure(error)
        }
    }

    private func reportRefreshFailure(_ error: Error) {
        let providerError = error as? FestivalDataProviderError
        guard var data = loadedFestivalData else {
            festivalData = .failure(providerError?.reason ?? .apiNotResponding)
            return
        }
        let checkedAt = Date.now
        data.provenance?.refreshCheckedAt = checkedAt
        festivalData = .success(data)
        guard let source = data.provenance?.source.fallback else { return }
        festivalDataFallbackStatus = FestivalDataFallbackStatus(
            source: source,
            failure: providerError?.failure
                ?? FestivalDataDownloadFailure(owner: error is URLError ? .connection : .unknown),
            checkedAt: checkedAt)
    }

    private func loadBundle(token: Int64) async {
        do {
            guard let data = try await adapter.loadBundledProgram(), isCurrent(token) else { return }
            try install(data)
        } catch {
            guard isCurrent(token) else { return }
            AppLog.data.error("Cannot load bundled program: \(error.localizedDescription)")
        }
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
            if launchState == .restoredCache { launchState = .initial }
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
        defer {
            activeRefresh = false;
            lastActive = now
        }
        let needsProgram =
            loadedFestivalData == nil
            || (adapter.canRefresh
                && (isFestivalDataCacheStale || now.timeIntervalSince(lastActive ?? .distantPast) >= 20))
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
        if launchState == .loaded {
            await refreshOnAppActive(now: now);
            return
        }
        defer { launchState = loadedFestivalData == nil ? .initial : .loaded }
        await refreshSchedule(
            reloadProgram: launchState != .restoredCache || isFestivalDataCacheStale, now: now)
        guard !Task.isCancelled else { return }
        newsStore.scheduleLaunchRefresh()
    }

    private func loadBundledScreenshotData() {
        do {
            guard let data = try adapter.loadScreenshotProgram(at: ScreenshotRuntime.referenceDate) else {
                throw FestivalLoadingError.unavailable
            }
            try install(data)
        } catch { festivalData = .failure(.couldNotLoadFromFile) }
        newsStore.loadBundledScreenshotData()
    }
}

private extension FestivalDataSource {
    var fallback: FestivalDataFallbackSource? {
        switch self {
        case .staleCache: .staleCache
        case .bundledBackup: .bundledBackup
        default: nil
        }
    }
}
