import Foundation
import RudolstadtCore
import OSLog

struct FestivalProgramInput: Sendable {
    let program: FestivalProgram
    let artistSimilarities: ArtistSimilarityCatalog?
    let walkingDistanceMatrix: StageWalkingDistanceMatrix
    let identity: FestivalIdentity?
    let eventDetails: FeatureAvailability<EventDetailsFeature>
    let cachedAt: Date?
}

protocol FestivalDataProviding: Sendable {
    func loadBundledData() -> FileLoadingResult<FestivalProgramInput>
    func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry]
}

extension FestivalDataProviding { func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry] { [] } }

protocol RefreshableFestivalDataProviding: FestivalDataProviding {
    func loadCachedData(_ mode: FestivalCacheRead) -> FileLoadingResult<FestivalProgramInput>
    /// Returns downloaded data even if caching fails.
    func refresh() async throws -> FestivalProgramInput
    func deleteCache() async -> Bool
    func loadArtistLinks() -> [String: ArtistLinks]
}

enum FestivalRefreshFailure: Sendable {
    case festivalSide, appSide, connection, unknown

    init(_ error: Error) {
        let error = error as NSError
        switch error.kotlinException {
        case let http as RemoteHttpError:
            switch HttpPolicy.shared.failureOwner(statusCode: http.statusCode) {
            case .server: self = .festivalSide
            case .client: self = .appSide
            default: self = .unknown
            }
        case is RemoteDecodingError: self = .appSide
        default: self = error.domain == NSURLErrorDomain ? .connection : .unknown
        }
    }
}

actor RudolstadtFestivalDataProvider: RefreshableFestivalDataProviding {
    private nonisolated let cache: any FestivalDataCaching
    private let fetcher: any FestivalDataFetching
    private nonisolated let extraData: ExtraDataCollection?
    private let refreshGeneration = RefreshGeneration()

    init(
        fetcher: any FestivalDataFetching = APIClient(), cache: any FestivalDataCaching,
        extraData: ExtraDataCollection? = nil
    ) {
        self.fetcher = fetcher
        self.cache = cache
        self.extraData = extraData
    }

    nonisolated func loadCachedData(_ mode: FestivalCacheRead) -> FileLoadingResult<FestivalProgramInput> {
        cache.loadCachedProgram(mode, extraData: resolvedExtraData())
    }

    nonisolated func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        cache.loadBundledFestivalDataBackup(extraData: resolvedExtraData())
    }

    func refresh() async throws -> FestivalProgramInput {
        let generation = refreshGeneration.begin()
        try Task.checkCancellation()
        let apiData = try await fetcher.fetchFestivalData()
        try Task.checkCancellation()
        try KotlinCore.bridge.validateRudolstadtYear(
            payload: apiData, year: Int32(FestivalConfiguration.year))
        let extraData = resolvedExtraData()
        let program = try convertFestivalSourceToProgram(apiData: apiData, extraData: extraData)
        let data = try program.sourceInput()
        try Task.checkCancellation()
        if refreshGeneration.isCurrent(token: generation),
            !cache.storeFestivalProgram(program, source: apiData, extraData: extraData)
        {
            AppLog.data.error("Downloaded festival data but failed to cache it")
        }
        return data
    }

    func deleteCache() -> Bool {
        _ = refreshGeneration.begin()
        return cache.deleteCachedFestivalData()
    }

    nonisolated func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry] {
        loadBrowseTaxonomyFromResource(fileName: "browse_taxonomy") ?? []
    }

    nonisolated func loadArtistLinks() -> [String: ArtistLinks] { parseArtistLinks() }

    private nonisolated func resolvedExtraData() -> ExtraDataCollection {
        extraData ?? loadExtraDataFromResource(fileName: "extra_data") ?? .empty()
    }
}
