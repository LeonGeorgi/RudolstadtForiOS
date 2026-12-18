import RudolstadtCore
import Foundation
@testable import Rudolstadt

extension BundledFestival {
    static func archive(_ year: Int32) -> Self {
        Self(definition: FestivalDefinitions.shared.rudolstadt(year: year, archive: true))
    }
    static let ludwigsburg = Self(definition: FestivalDefinitions.shared.ludwigsburg)
}

final class FestivalProfilePersistenceSpy: FestivalProfilePersisting, @unchecked Sendable {
    private let lock = NSLock()
    private let loadedCache: FestivalProfileCache?
    private let legacyProfile: CachedOwnerFestivalProfile
    private var persistedCachesStorage: [FestivalProfileCache] = []

    init(
        loadedCache: FestivalProfileCache? = nil,
        legacyProfile: CachedOwnerFestivalProfile
    ) {
        self.loadedCache = loadedCache
        self.legacyProfile = legacyProfile
    }

    func loadCache() -> FestivalProfileCache? {
        loadedCache
    }

    func loadLegacyOwnerProfile() -> CachedOwnerFestivalProfile {
        legacyProfile
    }

    func persist(_ cache: FestivalProfileCache) {
        lock.lock()
        persistedCachesStorage.append(cache)
        lock.unlock()
    }

    var persistedCaches: [FestivalProfileCache] {
        lock.lock()
        defer { lock.unlock() }
        return persistedCachesStorage
    }
}

actor HTTPClientStub: HTTPClient {
    typealias Handler = @Sendable (URL) async throws -> HTTPResponse

    private let handler: Handler
    private(set) var requestedURLs: [URL] = []

    init(handler: @escaping Handler) {
        self.handler = handler
    }

    func data(from url: URL) async throws -> HTTPResponse {
        requestedURLs.append(url)
        return try await handler(url)
    }
}

final class FestivalDataFetcherStub: @unchecked Sendable, FestivalDataFetching {
    private let lock = NSLock()
    private let result: Result<RudolstadtPayload, Error>
    private var storedFetchCallCount = 0

    var fetchCallCount: Int {
        lock.withLock { storedFetchCallCount }
    }

    init(data: RudolstadtPayload) {
        result = .success(data)
    }

    init(error: Error) {
        result = .failure(error)
    }

    func fetchFestivalData() async throws -> RudolstadtPayload {
        lock.withLock {
            storedFetchCallCount += 1
        }
        return try result.get()
    }
}

extension FestivalProgramInput {
    init(fixture: FestivalData, cachedAt: Date? = nil) {
        self.init(program: fixture.coreProgram, artistSimilarities: fixture.artistSimilarities,
            walkingDistanceMatrix: fixture.walkingDistanceMatrix, identity: fixture.identity,
            eventDetails: fixture.features.eventDetails, cachedAt: cachedAt)
    }

    var fixtureData: FestivalData {
        FestivalData(program: program, artistSimilarities: artistSimilarities,
            walkingDistanceMatrix: walkingDistanceMatrix, identity: identity,
            features: FestivalFeatures(eventDetails: eventDetails))
    }
}

extension FestivalEdition {
    static func archive(_ year: Int) -> FestivalEdition {
        guard let edition = FestivalEdition(year: year), edition.isArchive else {
            preconditionFailure("Missing archive fixture for \(year)")
        }
        return edition
    }

    func prepare(_ fixture: FestivalData, source: FestivalDataSource) throws -> FestivalData {
        try prepare(FestivalProgramInput(fixture: fixture), source: source)
    }
}

private extension FileLoadingResult where T == FestivalData {
    func inputs(cachedAt: Date? = nil) -> FileLoadingResult<FestivalProgramInput> {
        switch self {
        case .loaded(let data): return .loaded(FestivalProgramInput(fixture: data, cachedAt: cachedAt))
        case .stale(let data): return .stale(FestivalProgramInput(fixture: data, cachedAt: cachedAt))
        case .notFound: return .notFound
        case .unparsable: return .unparsable
        }
    }
}

final class FestivalDataCacheStub: @unchecked Sendable, FestivalDataCaching {
    private let lock = NSLock()
    private var loadResult: FileLoadingResult<FestivalData>
    private let bundledFestivalResult: FileLoadingResult<FestivalData>
    private let bundledNewsResult: FileLoadingResult<[NewsItem]>
    private let storeResult: Bool
    private let modificationDate: Date?
    private var storedLoadCallCount = 0
    private var storedStoreCallCount = 0
    private var storedBundledFestivalLoadCallCount = 0

    var loadCallCount: Int {
        lock.withLock { storedLoadCallCount }
    }

    var storeCallCount: Int {
        lock.withLock { storedStoreCallCount }
    }

    var bundledFestivalLoadCallCount: Int {
        lock.withLock { storedBundledFestivalLoadCallCount }
    }

    init(
        loadResult: FileLoadingResult<FestivalData> = .notFound,
        bundledFestivalResult: FileLoadingResult<FestivalData> = .notFound,
        bundledNewsResult: FileLoadingResult<[NewsItem]> = .notFound,
        storeResult: Bool = true,
        modificationDate: Date? = nil
    ) {
        self.loadResult = loadResult
        self.bundledFestivalResult = bundledFestivalResult
        self.bundledNewsResult = bundledNewsResult
        self.storeResult = storeResult
        self.modificationDate = modificationDate
    }

    func loadCachedProgram(_ mode: FestivalCacheRead, extraData: ExtraDataCollection)
        -> FileLoadingResult<FestivalProgramInput> {
        guard mode == .allowConversion else { return .notFound }
        return lock.withLock {
            storedLoadCallCount += 1
            return loadResult.inputs(cachedAt: modificationDate)
        }
    }

    func setLoadResult(_ result: FileLoadingResult<FestivalData>) {
        lock.withLock { loadResult = result }
    }

    func loadBundledFestivalDataBackup(
        extraData: ExtraDataCollection
    ) -> FileLoadingResult<FestivalProgramInput> {
        lock.withLock {
            storedBundledFestivalLoadCallCount += 1
        }
        return bundledFestivalResult.inputs()
    }

    func storeFestivalProgram(
        _ program: FestivalProgram, source: RudolstadtPayload, extraData: ExtraDataCollection
    ) -> Bool {
        lock.withLock {
            storedStoreCallCount += 1
        }
        return storeResult
    }

    func deleteCachedFestivalData() -> Bool {
        true
    }

    func loadBundledNewsBackup() -> FileLoadingResult<[NewsItem]> {
        bundledNewsResult
    }
}

actor ControlledFestivalDataFetcher: FestivalDataFetching {
    private var continuations: [CheckedContinuation<RudolstadtPayload, Error>] = []

    var fetchCallCount: Int {
        continuations.count
    }

    func fetchFestivalData() async throws -> RudolstadtPayload {
        try await withCheckedThrowingContinuation { continuation in
            continuations.append(continuation)
        }
    }

    func resumeFetch(at index: Int, with data: RudolstadtPayload) {
        continuations[index].resume(returning: data)
    }
}

final class FestivalDataProviderStub: RefreshableFestivalDataProviding, @unchecked Sendable {
    let cacheModificationDate: Date?
    private let cachedData: FileLoadingResult<FestivalData>
    private let bundledData: FileLoadingResult<FestivalData>
    private let refreshResult: Result<FestivalData, Error>
    private let taxonomy: [BrowseTaxonomyEntry]
    private let links: [String: ArtistLinks]

    init(
        cachedData: FileLoadingResult<FestivalData> = .notFound,
        bundledData: FileLoadingResult<FestivalData> = .notFound,
        refreshResult: Result<FestivalData, Error> = .failure(URLError(.notConnectedToInternet)),
        cacheModificationDate: Date? = nil,
        taxonomy: [BrowseTaxonomyEntry] = [],
        links: [String: ArtistLinks] = [:]
    ) {
        self.cachedData = cachedData
        self.bundledData = bundledData
        self.refreshResult = refreshResult
        self.cacheModificationDate = cacheModificationDate
        self.taxonomy = taxonomy
        self.links = links
    }

    func loadCachedData(_ mode: FestivalCacheRead) -> FileLoadingResult<FestivalProgramInput> {
        mode == .convertedOnly ? .notFound : cachedData.inputs(cachedAt: cacheModificationDate)
    }
    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> { bundledData.inputs() }
    func refresh() async throws -> FestivalProgramInput {
        FestivalProgramInput(fixture: try refreshResult.get())
    }
    func deleteCache() -> Bool { true }
    func loadBrowseTaxonomy() -> [BrowseTaxonomyEntry] { taxonomy }
    func loadArtistLinks() -> [String: ArtistLinks] { links }
}

final class NewsAPIStub: NewsFetching {
    var newsToReturn: [NewsRecord]
    var fetchCallCount = 0
    var error: Error?
    var fetchHandler: (() async throws -> [NewsRecord])?

    init(newsToReturn: [NewsRecord] = []) {
        self.newsToReturn = newsToReturn
    }

    func fetchNews() async throws -> [NewsRecord] {
        fetchCallCount += 1
        if let fetchHandler { return try await fetchHandler() }
        if let error { throw error }
        return newsToReturn
    }
}

final class NewsCacheStub: NewsCaching {
    var deleteSucceeds = false
    func deleteCachedNews() -> Bool {
        if deleteSucceeds { loadResult = .notFound }
        return deleteSucceeds
    }
    var loadResult: FileLoadingResult<[NewsItem]>
    var bundledResult: FileLoadingResult<[NewsItem]> = .notFound
    var storeSucceeds = true
    var storeCallCount = 0
    var storedNewsIds: [Int] = []
    var isFileOlderThanReturnValue = true
    var requestedOlderThanDate: Date?

    init(loadResult: FileLoadingResult<[NewsItem]>) {
        self.loadResult = loadResult
    }

    func loadNewsFromFile() -> FileLoadingResult<[NewsItem]> {
        loadResult
    }

    func loadBundledNewsBackup() -> FileLoadingResult<[NewsItem]> {
        bundledResult
    }

    func storeAPINewsToFile(news: [NewsRecord], fileName: String) -> Bool {
        storeCallCount += 1
        storedNewsIds = news.map { Int($0.recordID) }
        return storeSucceeds
    }

    func isFileOlderThan(fileName: String, date: Date?) -> Bool {
        requestedOlderThanDate = date
        return isFileOlderThanReturnValue
    }
}

final class NewsNotifierStub: NewsNotifying {
    var notifiedItemIds: [Int] = []
    var attemptedItemIds: [Int] = []
    var failingIDs: Set<Int> = []
    var notifyHandler: ((NewsItem) async throws -> Void)?

    func notifyUser(of item: NewsItem) async throws {
        attemptedItemIds.append(item.id)
        if let notifyHandler { try await notifyHandler(item) }
        if failingIDs.contains(item.id) { throw URLError(.unknown) }
        notifiedItemIds.append(item.id)
    }
}

struct HTTPResponse: Sendable {
    let data: Data
    let statusCode: Int?
}

protocol HTTPClient: Sendable {
    func data(from url: URL) async throws -> HTTPResponse
}

// The native tests inject bytes into the same Kotlin repository used by Ktor in production.
final class TestHTTPSource: NSObject, AppleHttpSource, @unchecked Sendable {
    let client: any HTTPClient
    init(_ client: any HTTPClient) { self.client = client }

    func get(url: String, completion: @escaping (AppleHttpResponse?, Error?) -> Void) -> () -> Void {
        let task = Task {
            do {
                guard let url = URL(string: url) else { throw URLError(.badURL) }
                let response = try await client.data(from: url)
                guard let status = response.statusCode else { throw URLError(.badServerResponse) }
                completion(AppleHttpResponse(statusCode: Int32(status), data: response.data), nil)
            } catch { completion(nil, error) }
        }
        return { task.cancel() }
    }
}

extension APIClient {
    init(httpClient: any HTTPClient, baseURL: URL = productionBaseURL) {
        self.init(remote: AppleRemoteClient(source: TestHTTPSource(httpClient)), baseURL: baseURL)
    }
}

extension AppleMusicPreviewService {
    init(loader: @escaping @Sendable (URL) async throws -> HTTPResponse) {
        self.init(remote: AppleRemoteClient(source: TestHTTPSource(HTTPClientStub(handler: loader))))
    }
}
