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
    private var artistIndex: (artists: [ObjectIdentifier], localeID: String, value: ArtistOverviewIndex)?

    func artistOverviewIndex(for artists: [Artist], locale: Locale) -> ArtistOverviewIndex {
        let identity = artists.map(ObjectIdentifier.init)
        if let artistIndex, artistIndex.artists == identity, artistIndex.localeID == locale.identifier {
            return artistIndex.value
        }
        let index = ArtistOverviewIndex(artists, locale: locale)
        artistIndex = (identity, locale.identifier, index)
        return index
    }

    @Published var festivalData: LoadingEntity<FestivalData> = .loading {
        didSet {
            if case .success = festivalData { cacheWasDeleted = false }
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
    let recommendationStore = RecommendationStore()
    let edition: FestivalEdition
    let adapter: any FestivalAdapter
    let recommendationService: any RecommendationProviding
    let festivalProfileStore: FestivalProfileStore
    nonisolated static let year = FestivalConfiguration.year
    var onWatchSnapshotInputsChange: (() -> Void)?
    private var pendingRecommendationRefreshTask: Task<Void, Never>?
    private var initialNewsTask: Task<Void, Never>?
    private var newsRefreshTask: Task<Void, Never>?
    private var downloadTask: Task<FestivalData, Error>?

    var metadata: FestivalMetadata { adapter.metadata }
    var features: FestivalFeatures { loadedFestivalData?.features ?? FestivalFeatures() }
    var hasNews: Bool { newsStore.isSupported }
    var automaticPlanning: FeatureAvailability<any FestivalAutomaticPlanningProviding> { features.automaticPlanning }
    var isFestivalDataCacheStale: Bool {
        guard let source = festivalDataProvenance?.source else { return true }
        return source == .staleCache || source == .bundledBackup
    }
    var artistLinks: [String: ArtistLinks]? {
        guard case .success(let data) = festivalData else { return nil }
        var result = [String: ArtistLinks]()
        for artist in data.artists {
            let links = artist.additionalLinks
            let spotify = links.first { $0.id == "spotify" }?.destination.absoluteString
            let apple = links.first { $0.id == "appleMusic" }?.destination.absoluteString
            guard spotify != nil || apple != nil else { continue }
            let preview: ArtistAppleMusicPreviewSelection
            switch artist.musicPreview {
            case .automatic: preview = .automatic
            case .disabled: preview = .disabled
            case .songURL(let url): preview = .songURL(url.absoluteString)
            }
            let value = ArtistLinks(spotifyURL: spotify, appleMusicURL: apple, appleMusicPreviewSelection: preview)
            result[artist.name] = value
            result[normalizeArtistLinkKey(artist.name)] = value
        }
        return result
    }

    var browseTaxonomy: [BrowseTaxonomyEntry] {
        (features.groupings.value?.groupings.first { $0.id == "genre" }?.groups ?? []).map {
            BrowseTaxonomyEntry(id: $0.id, labelDE: $0.title.resolved(locale: Locale(identifier: "de")),
                labelEN: $0.title.resolved(locale: Locale(identifier: "en")))
        }
    }
    func localizedBrowseGenreLabel(for id: String) -> String {
        features.groupings.value?.groupings.flatMap(\.groups).first { $0.id == id }?.title.resolved() ?? id
    }

    init(festivalProfileStore: FestivalProfileStore? = nil, userSettings: UserSettings? = nil,
        newsService: NewsService? = nil, recommendationService: RecommendationProviding? = nil,
        edition: FestivalEdition = .current, festivalAdapter: (any FestivalAdapter)? = nil,
         bundledNewsLoader: (any BundledNewsLoading)? = nil, loadInitialData: Bool = true) {
        let settings = userSettings ?? UserSettings()
        let resolvedAdapter: any FestivalAdapter
        if let festivalAdapter { resolvedAdapter = festivalAdapter }
        else if let registered = FestivalRegistry.catalog.adapter(for: edition.identity) { resolvedAdapter = registered }
        else { preconditionFailure("Unregistered festival") }
        let resolvedEdition = FestivalEdition(metadata: resolvedAdapter.metadata)
        self.edition = resolvedEdition
        self.adapter = resolvedAdapter
        if let festivalProfileStore { self.festivalProfileStore = festivalProfileStore }
        else {
            self.festivalProfileStore = FestivalRegistry.makeProfileStore(metadata: resolvedAdapter.metadata, defaults: settings.userDefaults)
        }
        let declared = resolvedAdapter.metadata.userDataPolicy
        precondition(declared.savedEvents != .readOnly || self.festivalProfileStore.userDataPolicy.savedEvents != .editable)
        precondition(declared.artistRatings != .readOnly || self.festivalProfileStore.userDataPolicy.artistRatings != .editable)
        precondition(declared.artistNotes != .readOnly || self.festivalProfileStore.userDataPolicy.artistNotes != .editable)
        if let newsService {
            self.newsStore = NewsStore(service: newsService, bundledNewsLoader: bundledNewsLoader ?? Self.makeDefaultDataLoader())
        } else {
            self.newsStore = NewsStore(feature: resolvedAdapter.services.news, identity: resolvedAdapter.metadata.identity)
        }
        self.recommendationService = recommendationService ?? RecommendationService(calendar: resolvedAdapter.metadata.calendar)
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
                let news = newsStore
                initialNewsTask = Task { await news.loadCachedSnapshot() }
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
        pendingRecommendationRefreshTask?.cancel()
        initialNewsTask?.cancel()
        newsRefreshTask?.cancel()
        downloadTask?.cancel()
    }

    func loadOrRefreshFestivalData() async {
        downloadTask?.cancel()
        let token = generation.begin()
        let session = ProgramLoadSession(refreshable: adapter.loadingStrategy == .refreshable,
            hasConfirmedProgram: loadedFestivalData != nil)
        var cached: FestivalData?
        do {
            cached = try await adapter.loadCachedProgram()
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            if let cached { try install(cached) }
        } catch {
            guard !Task.isCancelled, generation.isCurrent(token: token) else { return }
            cached = nil
        }
        let action = session.cacheRead(accepted: cached != nil,
            fresh: cached?.provenance?.source == .cache)
        if action == .readBundle {
            let loaded = await loadBundle(token: token)
            if !loaded, !Task.isCancelled, generation.isCurrent(token: token), loadedFestivalData == nil {
                festivalData = .failure(.couldNotLoadFromFile)
            }
            return
        }
        guard action == .refresh else { return }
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
            let failure = error.appFailure
            if session.remoteFailed() == .readBundle { _ = await loadBundle(token: token) }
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
                        failure: failure.native, checkedAt: checkedAt)
                }
            } else {
                festivalData = .failure(FailureReason(rawValue: failure.reason) ?? .apiNotResponding)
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
        var data = try input.prepared(using: metadata)
        data.detailCatalog = data.makeDetailCatalog()
        festivalDataFallbackStatus = nil
        festivalData = .success(data)
    }

    func deleteCachedFestivalData() async -> Bool {
        do {
            try await adapter.deleteCache()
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
        let token = recommendationStore.viewModel.beginCalculation(
            hasProgram: loadedFestivalData != nil,
            planning: automaticPlanning.isSupported ? (automaticPlanning.value == nil ? "unavailable" : "available")
                : (loadedFestivalData?.metadata == nil ? "available" : "unsupported"))
        guard let current = token?.int64Value, let data = loadedFestivalData else { return }
        let service = recommendationService
        let saved = festivalProfileStore.savedEvents
        let ratings = festivalProfileStore.ratings
        let result = await withTaskGroup(of: RecommendationSnapshot.self) { group in
            group.addTask(priority: .userInitiated) {
                service.buildSnapshot(data: data, savedEventIds: saved, ratings: ratings, now: now)
            }
            return await group.next() ?? RecommendationSnapshot(recommendedEventIds: [], estimatedEventDurations: [:])
        }
        guard !Task.isCancelled else { return }
        recommendationStore.update(result, generatedAt: now, token: current, savedEventIDs: saved)
    }

    func scheduleRecommendationRefresh(now: Date = .now) {
        pendingRecommendationRefreshTask?.cancel()
        _ = recommendationStore.viewModel.inputsChanged()
        guard loadedFestivalData?.metadata == nil || automaticPlanning.value != nil else { return }
        pendingRecommendationRefreshTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(180))
            } catch { return }
            await self?.refreshRecommendations(now: now)
        }
    }

    func refreshOnAppActive(now: Date = .now) async {
        guard !activeRefresh else { return }
        activeRefresh = true
        defer { activeRefresh = false; lastActive = now }
        if !ScreenshotRuntime.isEnabled {
            if loadedFestivalData == nil || (adapter.loadingStrategy == .refreshable &&
                (isFestivalDataCacheStale || now.timeIntervalSince(lastActive ?? .distantPast) >= 20)) {
                await loadOrRefreshFestivalData()
            }
            guard !Task.isCancelled else { return }
            await newsStore.refreshNewsIfNecessary()
        }
        guard !Task.isCancelled else { return }
        await refreshRecommendations(now: ScreenshotRuntime.isEnabled ? ScreenshotRuntime.referenceDate : now)
    }

    func loadFestivalContentForAppLaunch(now: Date = .now) async {
        if launchLoaded { await refreshOnAppActive(now: now); return }
        defer { initialCacheRestored = false; launchLoaded = loadedFestivalData != nil }
        if !ScreenshotRuntime.isEnabled && (!initialCacheRestored || isFestivalDataCacheStale) {
            await loadOrRefreshFestivalData()
        }
        guard !Task.isCancelled else { return }
        await refreshRecommendations(now: ScreenshotRuntime.isEnabled ? ScreenshotRuntime.referenceDate : now)
        guard !Task.isCancelled else { return }
        newsRefreshTask?.cancel()
        newsRefreshTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            await self?.newsStore.refreshNewsIfNecessary()
        }
    }

    private func loadBundledScreenshotData() {
        // Screenshot seeding is synchronous by design and belongs to this explicit data source.
        guard let adapter = adapter as? FestivalSourceAdapter else { return }
        switch adapter.source.loadBundledData() {
        case .loaded(let data), .stale(let data):
            do { try install(adapter.prepare(data, source: .screenshot, updatedAt: ScreenshotRuntime.referenceDate)) }
            catch { festivalData = .failure(.couldNotLoadFromFile) }
        case .notFound, .unparsable: festivalData = .failure(.couldNotLoadFromFile)
        }
        newsStore.loadBundledScreenshotData()
    }
}
