import RudolstadtCore
import Foundation
import Testing
@testable import Rudolstadt

struct ArtistSimilarityTests {
    private func makeCatalog(festivalYear: Int, similarArtistIDsByArtistID: [Int: [Int]]) -> ArtistSimilarityCatalog {
        ArtistSimilarityCatalog(
            festivalYear: Int32(festivalYear),
            similarArtistIDsByArtistID: Dictionary(uniqueKeysWithValues: similarArtistIDsByArtistID.map {
                (KotlinLong(value: Int64($0.key)), KotlinCore.ids($0.value))
            }))
    }

    @Test
    func preservesExportedRankingAndLimitsResults() {
        let artists = (1...5).map { TestFixtures.artist(id: $0) }
        let catalog = makeCatalog(
            festivalYear: 2026, similarArtistIDsByArtistID: [1: [3, 5, 2]]
        )

        #expect(catalog.similarArtists(
            to: artists[0], among: artists, festivalYear: 2026
        ).map(\.id) == [3, 5, 2])
        #expect(catalog.similarArtists(
            to: artists[0], among: artists, festivalYear: 2026, limit: 2
        ).map(\.id) == [3, 5])
    }

    @Test
    func filtersUnavailableHiddenAndCurrentArtistBeforeApplyingLimit() {
        let artist = TestFixtures.artist(id: 1)
        let catalog = makeCatalog(
            festivalYear: 2026, similarArtistIDsByArtistID: [1: [1, 2, 3, 5, 6]]
        )
        let liveArtists = [
            artist,
            TestFixtures.artist(id: 3, hiddenFromArtistList: true),
            TestFixtures.artist(id: 5), TestFixtures.artist(id: 6),
        ]

        #expect(catalog.similarArtists(
            to: artist, among: liveArtists, festivalYear: 2026, limit: 1
        ).map(\.id) == [5])
    }

    @Test
    func requiresMatchingYearKnownIDAndPositiveLimit() {
        let artists = (1...2).map { TestFixtures.artist(id: $0) }
        let catalog = makeCatalog(
            festivalYear: 2026, similarArtistIDsByArtistID: [1: [2]]
        )

        #expect(catalog.similarArtists(
            to: artists[0], among: artists, festivalYear: 2027
        ).isEmpty)
        #expect(catalog.similarArtists(
            to: TestFixtures.artist(id: 99), among: artists, festivalYear: 2026
        ).isEmpty)
        #expect(catalog.similarArtists(
            to: artists[0], among: artists, festivalYear: 2026, limit: 0
        ).isEmpty)
    }

    @Test
    func nameCorrectionsDoNotRemoveMatches() {
        let artist = TestFixtures.artist(id: 1, name: "Corrected source name")
        let candidate = TestFixtures.artist(id: 2, name: "Corrected candidate name")
        let catalog = makeCatalog(
            festivalYear: 2026, similarArtistIDsByArtistID: [1: [2]]
        )
        #expect(catalog.similarArtists(
            to: artist, among: [artist, candidate], festivalYear: 2026
        ).map(\.name) == [candidate.name])
    }

    @Test
    func archivedCatalogResolvesRealProgramAndCapsListsAtFive() throws {
        let url = try #require(Bundle.main.url(
            forResource: "2026_rudolstadt_data", withExtension: "json"
        ))
        let program = try RudolstadtArchiveDataProvider.decode(Data(contentsOf: url), year: 2026).program
        let catalogURL = try #require(Bundle.main.url(
            forResource: "2026_artist_similarities", withExtension: "json"))
        let catalog = try ArtistSimilarityCatalog.companion.decode(
            source: String(contentsOf: catalogURL, encoding: .utf8))
        #expect(catalog.festivalYear == 2026)
        let programIDs = Set(program.artists.map(\.artistID))
        #expect(!catalog.similarArtistIDsByArtistID.isEmpty)
        for (artistID, candidateIDs) in catalog.similarArtistIDsByArtistID {
            #expect(programIDs.contains(artistID.int64Value))
            #expect(candidateIDs.allSatisfy { programIDs.contains($0.int64Value) && $0 != artistID })
        }
        #expect(program.artists.contains { artist in
            !catalog.similarArtists(
                to: artist, among: program.artists, festivalYear: 2026
            ).isEmpty
        })
        for artist in program.artists {
            let matches = catalog.similarArtists(
                to: artist, among: program.artists, festivalYear: 2026
            )
            #expect(matches.count <= 5)
            #expect(matches.allSatisfy { $0.id != artist.id && !$0.hiddenFromArtistList })
        }
    }
}
