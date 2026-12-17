import RudolstadtCore
import Foundation
import Testing

@testable import Rudolstadt

struct DataLoaderCacheMetadataTests {
    @Test(arguments: [false, true])
    func previousYearCacheIsRejectedWithoutRewritingIt(converted: Bool) throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        let resource = try #require(Bundle.main.url(
            forResource: "2026_rudolstadt_data", withExtension: "json"))
        let payload = try TestFixtures.sourcePayload(Data(contentsOf: resource))
        let cacheURL = loader.cacheFileURL(for: "rudolstadt_data.json")
        let original = Data(payload.sourceJSON.utf8)
        if converted {
            let program = try RudolstadtArchiveDataProvider.decode(original, year: 2026)
            #expect(loader.storeFestivalProgram(program.program, source: payload, extraData: .empty()))
        } else {
            try original.write(to: cacheURL)
        }
        let result = loader.loadCachedProgram(converted ? .convertedOnly : .allowConversion, extraData: .empty())
        guard case .unparsable = result else {
            Issue.record("A 2026 cache must not be published as the current program")
            return
        }
        #expect(try Data(contentsOf: cacheURL) == original)
    }

    @Test
    func previousYearDownloadCannotOverwriteConfirmedCurrentCache() async throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        #expect(try storeProgram(artistID: 1, using: loader))
        let cacheURL = loader.cacheFileURL(for: "rudolstadt_data.json")
        let original = try Data(contentsOf: cacheURL)
        let resource = try #require(Bundle.main.url(
            forResource: "2026_rudolstadt_data", withExtension: "json"))
        let oldPayload = try TestFixtures.sourcePayload(Data(contentsOf: resource))
        let provider = RudolstadtFestivalDataProvider(
            fetcher: FestivalDataFetcherStub(data: oldPayload), cache: loader, extraData: .empty())
        do {
            _ = try await provider.refresh()
            Issue.record("A 2026 response must fail before writing the current cache")
        } catch {
            #expect(try Data(contentsOf: cacheURL) == original)
        }
    }

    @Test
    func cachedFestivalDataModificationDateReadsCacheFileDate() throws {
        let cacheURL = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: cacheURL) }

        let loader = DataLoader(cacheURL: cacheURL)
        let cacheFileURL = loader.cacheFileURL(for: "rudolstadt_data.json")
        let expectedDate = Date(timeIntervalSince1970: 1_700_000_000)

        try Data("{}".utf8).write(to: cacheFileURL)
        try FileManager.default.setAttributes(
            [.modificationDate: expectedDate],
            ofItemAtPath: cacheFileURL.path
        )

        let actualDate = try #require(
            loader.cachedFestivalDataModificationDate()
        )
        #expect(
            abs(
                actualDate.timeIntervalSince1970
                    - expectedDate.timeIntervalSince1970
            ) <= 1
        )
    }

    @Test
    func cachedFestivalDataModificationDateReturnsNilWhenMissing() throws {
        let cacheURL = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: cacheURL) }

        let loader = DataLoader(cacheURL: cacheURL)

        #expect(loader.cachedFestivalDataModificationDate() == nil)
    }

    @Test
    func cacheOlderThanThreeHoursIsStaleForInjectedTime() throws {
        let cacheURL = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: cacheURL) }
        let now = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        let loader = DataLoader(
            cacheURL: cacheURL,
            calendar: TestFixtures.festivalCalendar,
            now: { now }
        )
        try createCacheFile(
            using: loader,
            fileName: "news.json",
            modificationDate: now.addingTimeInterval(-4 * 60 * 60)
        )

        #expect(loader.isFileStale(fileName: "news.json"))
    }

    @Test
    func cacheNewerThanThreeHoursIsFreshForInjectedTime() throws {
        let cacheURL = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: cacheURL) }
        let now = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        let loader = DataLoader(
            cacheURL: cacheURL,
            calendar: TestFixtures.festivalCalendar,
            now: { now }
        )
        try createCacheFile(
            using: loader,
            fileName: "news.json",
            modificationDate: now.addingTimeInterval(-2 * 60 * 60)
        )

        #expect(!loader.isFileStale(fileName: "news.json"))
    }

    @Test
    func festivalDataWriteReportsSuccessAndReplacesCache() throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)

        #expect(try storeProgram(artistID: 1, using: loader))
        #expect(try storeProgram(artistID: 2, using: loader))

        let cachedData = try Data(contentsOf: loader.cacheFileURL(for: "rudolstadt_data.json"))
        let cached = try TestFixtures.sourcePayload(cachedData)
        #expect(try TestFixtures.sourceRecords(cached, "artists").compactMap { $0["id"] as? Int } == [2])
    }

    @Test
    func failedConvertedWriteLeavesTheDownloadAvailableForLaterReads() throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        try FileManager.default.createDirectory(
            at: loader.cacheFileURL(for: "program-v2.plist"), withIntermediateDirectories: false)

        #expect(try storeProgram(artistID: 42, using: loader))
        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: .empty()),
            case .loaded(let recovered) = loader.loadCachedProgram(.allowConversion, extraData: .empty())
        else {
            Issue.record("Only the launch cache should be unavailable")
            return
        }
        #expect(recovered.program.artists.map(\.id) == [42])
    }

    @Test
    func failedFestivalDataWriteReportsFailureAndPreservesExistingCache() throws {
        let directory = try makeTemporaryCacheDirectory()
        let loader = DataLoader(cacheURL: directory)
        let fileURL = loader.cacheFileURL(for: "rudolstadt_data.json")
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700], ofItemAtPath: directory.path)
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
            try? FileManager.default.removeItem(at: directory)
        }
        #expect(try storeProgram(artistID: 1, using: loader))
        let previousCache = try Data(contentsOf: fileURL)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o400], ofItemAtPath: fileURL.path)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o500], ofItemAtPath: directory.path)

        #expect(try !storeProgram(artistID: 2, using: loader))
        #expect(try Data(contentsOf: fileURL) == previousCache)
    }

    @Test(arguments: [false, true])
    func legacyRawCacheIsConvertedOnceWithoutRewritingItsDownloadDate(hasOldConvertedCache: Bool) throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        let raw = TestFixtures.apiFestivalData(artistID: 1)
        try Data(raw.sourceJSON.utf8).write(to: loader.cacheFileURL(for: "rudolstadt_data.json"))
        let date = try #require(loader.cachedFestivalDataModificationDate())
        if hasOldConvertedCache {
            let old: [String: Any] = ["build": "1/old", "sourceHash": "old", "extraHash": "old",
                "programHash": "old", "programJSON": Data("{}".utf8)]
            try PropertyListSerialization.data(fromPropertyList: old, format: .binary, options: 0)
                .write(to: loader.cacheFileURL(for: "program-v1.plist"))
        }
        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: .empty()) else {
            Issue.record("The launch path must not convert a legacy cache synchronously")
            return
        }
        guard case .loaded(let migrated) = loader.loadCachedProgram(.allowConversion, extraData: .empty()),
            case .loaded(let restored) = DataLoader(cacheURL: directory)
                .loadCachedProgram(.convertedOnly, extraData: .empty())
        else {
            Issue.record("Expected the migrated fast cache")
            return
        }
        #expect(migrated.cachedAt == date)
        #expect(restored.cachedAt == date)
        #expect(migrated.program.artists.map(\.id) == [1])
        #expect(restored.program.artists.map(\.id) == [1])
        #expect(loader.cachedFestivalDataModificationDate() == date)
    }

    @Test(arguments: ["build", "programJSON"])
    func incompatibleOrCorruptConvertedCacheFallsBackToRawData(field: String) throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        try writeConvertedCache(using: loader)
        let file = loader.cacheFileURL(for: "program-v2.plist")
        var snapshot = try #require(
            PropertyListSerialization.propertyList(
                from: Data(contentsOf: file), format: nil) as? [String: Any])
        if field == "build" {
            snapshot[field] = "older-app-build"
        } else {
            snapshot[field] = Data("{}".utf8)
        }
        try PropertyListSerialization.data(fromPropertyList: snapshot, format: .binary, options: 0)
            .write(to: file)

        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: .empty()),
            case .loaded(let recovered) = loader.loadCachedProgram(.allowConversion, extraData: .empty()),
            case .loaded = loader.loadCachedProgram(.convertedOnly, extraData: .empty())
        else {
            Issue.record("A derived cache must be replaceable from the original cache")
            return
        }
        #expect(recovered.program.artists.map(\.id) == [1])
    }

    @Test
    func changedRawDataOrExtrasInvalidatesConvertedCache() throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        try writeConvertedCache(using: loader)
        let raw = TestFixtures.apiFestivalData(artistID: 2)
        try Data(raw.sourceJSON.utf8).write(to: loader.cacheFileURL(for: "rudolstadt_data.json"))
        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: .empty()),
            case .loaded(let refreshed) = loader.loadCachedProgram(.allowConversion, extraData: .empty())
        else {
            Issue.record("Expected the changed raw cache")
            return
        }
        #expect(refreshed.program.artists.map(\.id) == [2])
        let changedExtras = try KotlinCore.bridge.decodeProgramExtras(sourceJSON: #"{"data":{"Changed":{"browse_genres":[]}}}"#)
        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: changedExtras),
            case .loaded = loader.loadCachedProgram(.allowConversion, extraData: changedExtras),
            case .loaded = loader.loadCachedProgram(.convertedOnly, extraData: changedExtras)
        else {
            Issue.record("Changed enrichment must rebuild the derived cache")
            return
        }
    }

    @Test
    func convertedCacheUsesRawCacheAgeAndCannotOutliveDeletion() throws {
        let directory = try makeTemporaryCacheDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let now = Date.now
        let loader = DataLoader(cacheURL: directory, now: { now })
        try writeConvertedCache(using: loader)
        try FileManager.default.setAttributes(
            [.modificationDate: now.addingTimeInterval(-4 * 60 * 60)],
            ofItemAtPath: loader.cacheFileURL(for: "rudolstadt_data.json").path)
        guard case .stale(let data) = loader.loadCachedProgram(.convertedOnly, extraData: .empty())
        else {
            Issue.record("Converted data must not make an old download look fresh")
            return
        }
        #expect(data.program.artists.map(\.id) == [1])
        #expect(loader.deleteCachedFestivalData())
        #expect(
            !FileManager.default.fileExists(
                atPath: loader.cacheFileURL(for: "program-v2.plist").path))
        guard case .notFound = loader.loadCachedProgram(.convertedOnly, extraData: .empty()) else {
            Issue.record("Deleted program data must stay deleted")
            return
        }
    }

    private func writeConvertedCache(using loader: DataLoader) throws {
        #expect(try storeProgram(artistID: 1, using: loader))
    }

    private func storeProgram(artistID: Int, using loader: DataLoader) throws -> Bool {
        let source = TestFixtures.apiFestivalData(artistID: artistID)
        let program = try convertFestivalSourceToProgram(apiData: source, extraData: .empty())
        return loader.storeFestivalProgram(program, source: source, extraData: .empty())
    }

    private func createCacheFile(
        using loader: DataLoader,
        fileName: String,
        modificationDate: Date
    ) throws {
        let fileURL = loader.cacheFileURL(for: fileName)
        try Data("{}".utf8).write(to: fileURL)
        try FileManager.default.setAttributes(
            [.modificationDate: modificationDate],
            ofItemAtPath: fileURL.path
        )
    }

    private func makeTemporaryCacheDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
        return url
    }
}

struct NewsDiskCacheTests {
    @Test
    func atomicWriteReplacesValidCacheAndUnreadableCacheIsExplicit() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let loader = DataLoader(cacheURL: directory)
        #expect(
            loader.storeAPINewsToFile(
                news: [TestFixtures.apiNewsItem(id: 1, language: "en")], fileName: "news.json"))
        #expect(
            loader.storeAPINewsToFile(
                news: [TestFixtures.apiNewsItem(id: 2, language: "de")], fileName: "news.json"))
        switch loader.loadNewsFromFile() {
        case .loaded(let items), .stale(let items): #expect(items.map(\.id) == [2])
        default: Issue.record("Expected the replacement cache")
        }
        try Data("invalid JSON".utf8).write(to: loader.cacheFileURL(for: "news.json"))
        guard case .unparsable = loader.loadNewsFromFile() else {
            Issue.record("Corrupt cache must not look like an empty success")
            return
        }
    }

    @Test
    func failedAtomicWriteReportsFailureAndPreservesPreviousCache() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700], ofItemAtPath: directory.path)
            try? FileManager.default.removeItem(at: directory)
        }
        let loader = DataLoader(cacheURL: directory)
        #expect(
            loader.storeAPINewsToFile(
                news: [TestFixtures.apiNewsItem(id: 1, language: "en")], fileName: "news.json"))
        let original = try Data(contentsOf: loader.cacheFileURL(for: "news.json"))
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o500], ofItemAtPath: directory.path)
        #expect(
            !loader.storeAPINewsToFile(
                news: [TestFixtures.apiNewsItem(id: 2, language: "en")], fileName: "news.json"))
        #expect(try Data(contentsOf: loader.cacheFileURL(for: "news.json")) == original)
    }

    @Test
    func absentMetadataDoesNotSuppressRefresh() {
        let loader = DataLoader(
            cacheURL: FileManager.default.temporaryDirectory.appendingPathComponent(
                UUID().uuidString))
        #expect(loader.isFileOlderThan(fileName: "news.json", date: Date()))
    }
}
