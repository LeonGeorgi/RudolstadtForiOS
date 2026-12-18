import CryptoKit
import Foundation
import Nuke
import Testing
import UIKit
@testable import Rudolstadt

@MainActor
struct FantasyFestivalTests {
    @Test
    func registrationIsRestrictedToDebug() {
        let identity = FestivalIdentity(festivalID: "fantasy", editionID: "2027")
        #if DEBUG
        #expect(FestivalRegistry.catalog.edition(for: identity) != nil)
        #expect(FestivalEdition.availableEditions.contains { $0.identity == identity })
        #else
        #expect(FestivalRegistry.catalog.edition(for: identity) == nil)
        #expect(!FestivalEdition.availableEditions.contains { $0.identity == identity })
        #expect(Bundle.main.url(forResource: "program", withExtension: "json", subdirectory: "FantasyFestival") == nil)
        #endif
    }

    #if DEBUG
    @Test(arguments: [30, 150])
    func manyFavoriteArtistsProduceSeveralRecommendationsPerDay(favoriteCount: Int) async throws {
        let program = try #require(try await FantasyFestivalDataProvider.makeEdition().loadBundledProgram())
        let favorites = program.artists.prefix(favoriteCount)
        let ratings = Dictionary(uniqueKeysWithValues: favorites.map { ($0.id, 2) })
        let firstStart = try #require(program.events.compactMap(\.startDate).min())
        let snapshot = program.recommendedEventIDs(
            for: TestFixtures.profileState(ratings: ratings),
            now: firstStart.addingTimeInterval(-3600))
        let ids = Set(snapshot.map(\.intValue))
        let selected = program.events.filter { ids.contains($0.id) }
        #expect(Set(selected.map(\.artist.id)).count == selected.count)
        let planning = try #require(program.features.planning)
        for day in program.days {
            let concerts = selected.filter { $0.assignedDay?.id == day.id }.sorted(by: Event.precedes)
            #expect(concerts.count >= 2, "Expected several concerts on \(day.id), with \(favoriteCount) favorite artists")
            for (first, second) in zip(concerts, concerts.dropFirst()) {
                let walk = try #require(planning.walking(from: first.stage.placeKey, to: second.stage.placeKey))
                #expect(walk.approximate)
                let start = try #require(first.startDate)
                let nextStart = try #require(second.startDate)
                let duration = try #require(first.durationMinutes)
                let arrival = start.addingTimeInterval(Double(duration + Int(walk.transfer.walkingMinutes) + 2) * 60)
                #expect(arrival <= nextStart)
            }
        }
        print("Fantasy favorites: \(favoriteCount), recommended: \(selected.count), per day: \(program.days.map { day in selected.filter { $0.assignedDay?.id == day.id }.count })")
    }

    @Test
    func completeProgramCoversFourDaysAndRetainsMidnightConcerts() async throws {
        let adapter = FantasyFestivalDataProvider.makeEdition()
        let program = try #require(try await adapter.loadBundledProgram())
        #expect(program.identity == FantasyFestivalDataProvider.identity)
        #expect(program.provenance?.source == .bundledExperiment)
        #expect(!adapter.canRefresh)
        #expect(adapter.metadata.notices.isEmpty)
        #expect(program.artists.count == 150)
        #expect(program.stages.count == 12)
        #expect(program.events.count == 500)
        #expect(program.days.map(\.id) == ["2027-07-15", "2027-07-16", "2027-07-17", "2027-07-18"])
        #expect(Set(program.events.map(\.artist.id)).count == 150)
        #expect(Set(program.events.map(\.stage.id)).count == 12)
        #expect(program.events.allSatisfy { $0.hasCompleteMetadata && $0.eventDuration?.isEstimated == false })
        #expect(program.events.contains { $0.festivalHour >= 24 })
        #expect(Dictionary(grouping: program.events, by: \.assignedDay?.id).values.allSatisfy { $0.count == 125 })
        #expect(program.features.eventDetails.isSupported)
        #expect(program.features.planning != nil)
        #expect(program.features.map.value?.maps.count == 1)
        #expect(program.features.groupings.contains { $0.id == "genre" })
        let credits = try #require(program.features.information.first { $0.id == "fantasy-photo-credits" })
        #expect(credits.links.filter { $0.linkID.hasPrefix("photo-") }.count == 150)
        #expect(credits.links.contains { $0.linkID.hasPrefix("license-") })
        let textCredits = try #require(program.features.information.first { $0.id == "fantasy-text-credits" })
        #expect(textCredits.links.filter { $0.linkID != "text-license" }.count == 300)
        #expect(program.artists.allSatisfy {
            ($0.content.descriptions.texts["de"]?.count ?? 0) >= 400 && ($0.content.descriptions.texts["en"]?.count ?? 0) >= 400
        })
        #expect(program.artists.contains { ($0.content.descriptions.texts["de"]?.count ?? 0) > 3000 })
        #expect(program.artists.contains { ($0.content.descriptions.texts["en"]?.count ?? 0) > 3000 })
        #expect(program.artists.contains { $0.name == "Michael Jackson" })
        #expect(!DataStore(userSettings: TestFixtures.userSettings(), edition: adapter, loadInitialData: false).hasNews)
        #expect(adapter.publicLinks == nil)
    }

    @Test
    func eachActHasAnOfflinePhotoWithUniqueContentsAndAttribution() async throws {
        let program = try #require(try await FantasyFestivalDataProvider.makeEdition().loadBundledProgram())
        var imageHashes = Set<String>()
        var thumbnailHashes = Set<String>()
        for artist in program.artists {
            let imageURL = try #require(artist.fullImageUrl)
            let thumbnailURL = try #require(artist.thumbImageUrl)
            #expect(imageURL.isFileURL)
            #expect(thumbnailURL.isFileURL)
            let imageData = try Data(contentsOf: imageURL)
            let thumbnailData = try Data(contentsOf: thumbnailURL)
            imageHashes.insert(SHA256.hash(data: imageData).description)
            thumbnailHashes.insert(SHA256.hash(data: thumbnailData).description)
            #expect(UIImage(data: imageData) != nil)
            #expect(UIImage(data: thumbnailData) != nil)
            #expect(artist.content.links.compactMap(\.detailLink).contains { $0.id == "photo" && $0.destination.host == "commons.wikimedia.org" })
        }
        #expect(imageHashes.count == 150)
        #expect(thumbnailHashes.count == 150)
        // Exercise the same image pipeline as the actual artist views, using a
        // bundled file URL rather than relying only on direct UIImage decoding.
        let first = try #require(program.artists.first?.thumbImageUrl)
        let image = try await ImagePipeline.shared.image(for: first)
        #expect(image.size.width > 0)
    }

    @Test
    func personalStateIsIsolatedAndRestoresAfterSwitchingFestivals() async throws {
        let defaults = TestFixtures.isolatedUserDefaults()
        let adapter = FantasyFestivalDataProvider.makeEdition()
        let program = try #require(try await adapter.loadBundledProgram())
        let artist = try #require(program.artists.first)
        let event = try #require(program.events.first)
        let fantasy = FestivalRegistry.makeProfileStore(metadata: adapter.metadata, defaults: defaults)
        fantasy.setArtistRating(for: artist, rating: 2)
        fantasy.setArtistNote(for: artist, note: "Fantasy test note")
        fantasy.toggleSavedEvent(event)
        await fantasy.flushPendingPersistence()
        let restored = FestivalRegistry.makeProfileStore(metadata: adapter.metadata, defaults: defaults)
        #expect(!restored.usesFirebaseSync)
        #expect(restored.rating(for: artist.id) == 2)
        #expect(restored.artistNotes[String(artist.id)] == "Fantasy test note")
        #expect(restored.isEventSaved(event.id))
        let regular = FestivalRegistry.makeProfileStore(metadata: FestivalEdition.current.metadata, defaults: defaults)
        #expect(regular.artistNotes[String(artist.id)] == nil)
        #expect(!regular.isEventSaved(event.id))
    }
    #endif
}
