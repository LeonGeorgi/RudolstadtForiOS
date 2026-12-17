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

extension FestivalDataProviding {
    func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry] { [] }
}

protocol RefreshableFestivalDataProviding: FestivalDataProviding {
    func loadCachedData() -> FileLoadingResult<FestivalProgramInput>
    func loadInitialCachedData() -> FileLoadingResult<FestivalProgramInput>
    /// Returns downloaded data even if caching fails.
    func refresh() async throws -> FestivalProgramInput
    func deleteCache() async -> Bool
    func loadArtistLinks() -> [String: ArtistLinks]
}

extension RefreshableFestivalDataProviding {
    func loadInitialCachedData() -> FileLoadingResult<FestivalProgramInput> { .notFound }
}

struct FestivalDataProviderError: LocalizedError {
    let reason: FailureReason
    let failure: FestivalDataDownloadFailure
    let underlyingError: Error

    var errorDescription: String? { underlyingError.localizedDescription }
}

actor RudolstadtFestivalDataProvider: RefreshableFestivalDataProviding {
    private nonisolated let cache: any FestivalDataCaching
    private let fetcher: any FestivalDataFetching
    private nonisolated let extraData: ExtraDataCollection?
    private let refreshGeneration = RefreshGeneration()
    private static let cacheFileName = "rudolstadt_data.json"

    init(
        fetcher: any FestivalDataFetching = APIClient(),
        cache: any FestivalDataCaching,
        extraData: ExtraDataCollection? = nil
    ) {
        self.fetcher = fetcher
        self.cache = cache
        self.extraData = extraData
    }

    nonisolated func loadCachedData() -> FileLoadingResult<FestivalProgramInput> {
        cache.loadFestivalDataFromFile(extraData: resolvedExtraData())
    }

    nonisolated func loadInitialCachedData() -> FileLoadingResult<FestivalProgramInput> {
        cache.loadConvertedFestivalDataFromFile(extraData: resolvedExtraData())
    }

    nonisolated func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        cache.loadBundledFestivalDataBackup(extraData: resolvedExtraData())
    }

    func refresh() async throws -> FestivalProgramInput {
        let generation = refreshGeneration.begin()
        do {
            try Task.checkCancellation()
            let apiData = try await fetcher.fetchFestivalData()
            try Task.checkCancellation()
            try KotlinCore.bridge.validateRudolstadtYear(
                payload: apiData, year: Int32(FestivalConfiguration.year))
            let extraData = resolvedExtraData()
            let program = try convertFestivalSourceToProgram(
                apiData: apiData, extraData: extraData)
            let data = try program.sourceInput()
            try Task.checkCancellation()
            if refreshGeneration.isCurrent(token: generation) {
                let stored = cache.storeFestivalSourceToFile(
                    data: apiData,
                    fileName: Self.cacheFileName
                )
                if stored {
                    cache.storeConvertedFestivalDataToFile(
                        program: program, source: apiData, extraData: extraData)
                } else {
                    AppLog.data.error("Downloaded festival data but failed to cache it")
                }
            }
            return data
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw Self.providerError(from: error)
        }
    }

    func deleteCache() -> Bool {
        _ = refreshGeneration.begin()
        return cache.deleteCachedFestivalData()
    }

    nonisolated func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry] {
        loadBrowseTaxonomyFromResource(fileName: "browse_taxonomy") ?? []
    }

    nonisolated func loadArtistLinks() -> [String: ArtistLinks] {
        parseArtistLinks()
    }

    private nonisolated func resolvedExtraData() -> ExtraDataCollection {
        extraData ?? loadExtraDataFromResource(fileName: "extra_data") ?? .empty()
    }

    private static func providerError(from error: Error) -> FestivalDataProviderError {
        let reason: FailureReason
        let failure: FestivalDataDownloadFailure
        switch (error as NSError).kotlinException {
        case let httpError as RemoteHttpError:
            let statusCode = Int(httpError.statusCode)
            reason = HttpPolicy.shared.failureOwner(statusCode: Int32(statusCode)) == .server ? .festivalServerError : .apiNotResponding
            let owner: FestivalDataDownloadFailureOwner
            switch HttpPolicy.shared.failureOwner(statusCode: Int32(statusCode)) {
            case .server: owner = .festivalSide
            case .client: owner = .appSide
            default: owner = .unknown
            }
            failure = FestivalDataDownloadFailure(owner: owner, httpStatusCode: statusCode)
        case is RemoteDecodingError:
            reason = .apiNotResponding
            failure = FestivalDataDownloadFailure(owner: .appSide)
        default:
            reason = .apiNotResponding
            failure = FestivalDataDownloadFailure(
                owner: (error as NSError).domain == NSURLErrorDomain ? .connection : .unknown)
        }
        return FestivalDataProviderError(
            reason: reason, failure: failure, underlyingError: error
        )
    }
}
