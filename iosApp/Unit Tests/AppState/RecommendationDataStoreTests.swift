import Combine
import Foundation
import RudolstadtCore
import Testing
@testable import Rudolstadt

@MainActor
struct RecommendationDataStoreTests {
    @Test
    func manualProgramRefreshReplacesThePlanAndRejectsOlderResultsWithTheSameIDs() async throws {
        func program(hour: Int, duration: Int) -> FestivalData {
            let date = TestFixtures.date(dayInJuly: 3, hour: hour, minute: 0)
            let event = Event(id: 42, startDate: date, knownDate: date,
                stage: TestFixtures.stage(id: 1), artist: TestFixtures.artist(id: 1),
                durationMinutes: duration)
            return TestFixtures.festivalData(events: [event])
        }
        let source = FestivalDataProviderStub(refreshResult: .success(program(hour: 18, duration: 90)))
        let adapter = FestivalRegistry.rudolstadt(year: DataStore.year, source: source, archive: false)
        let store = DataStore(userSettings: TestFixtures.userSettings(),
            edition: adapter.edition, loadInitialData: false)
        try store.install(adapter.prepare(program(hour: 14, duration: 45), source: .cache))
        let now = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        let recommendations = store.recommendationStore
        await store.refreshRecommendations(now: now)
        #expect(store.loadedFestivalData?.events.first { $0.id == 42 }?.durationMinutes == 45)
        let oldToken = recommendations.viewModel.beginRefresh()

        await store.loadOrRefreshFestivalData(now: now)
        let refreshed = recommendations.state
        recommendations.viewModel.complete(
            token: oldToken, ids: KotlinCore.ids([42]), now: now.timeIntervalSince1970 - 1,
            savedEventIDs: [])

        #expect(store.loadedFestivalData?.events.first?.timeAsString == "18:00")
        #expect(store.loadedFestivalData?.events.first { $0.id == 42 }?.durationMinutes == 90)
        #expect(recommendations.state === refreshed)
        #expect(refreshed.phase == .ready)
    }

    @Test
    func recommendationRefreshPublishesCoherentResultsWithoutFestivalChanges() async {
        let profile = TestFixtures.festivalProfileStore()
        profile.toggleSavedEvent(Event.example)
        let store = DataStore(
            festivalProfileStore: profile,
            userSettings: TestFixtures.userSettings(),
            loadInitialData: false
        )
        store.festivalData = .success(TestFixtures.festivalData(events: [.example]))
        var festivalChanges = 0
        var newsChanges = 0
        var publishedResults: [RecommendationState] = []
        let festivalObservation = store.objectWillChange.sink { festivalChanges += 1 }
        let newsObservation = store.newsStore.objectWillChange.sink { newsChanges += 1 }
        let recommendationObservation = store.recommendationStore.objectWillChange
            .sink { publishedResults.append(store.recommendationStore.state) }
        defer {
            festivalObservation.cancel()
            newsObservation.cancel()
            recommendationObservation.cancel()
        }
        let generatedAt = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)

        await store.refreshRecommendations(now: generatedAt)

        #expect(festivalChanges == 0)
        #expect(newsChanges == 0)
        #expect(publishedResults.count == 2)
        guard let result = publishedResults.last, result.phase == .ready else {
            Issue.record("Expected a complete recommendation result")
            return
        }
        #expect(result.eventIDs.isEmpty)
        #expect(result.savedEventIDs.map(\.intValue) == [Event.example.id])
        #expect(result.generatedAt?.date == generatedAt)
        #expect(result === store.recommendationStore.viewModel.current)
    }

    @Test
    func observationReadsSharedSnapshotsAndReleasesItsOwner() {
        var store: RecommendationStore? = RecommendationStore()
        weak var owner: RecommendationStore?
        owner = store
        let model = store!.viewModel
        let initial = store!.state
        let other = RecommendationViewModel()
        var changes = 0
        let subscription = store!.objectWillChange.sink { changes += 1 }
        store!.forwardChanges(from: other)
        other.disable()
        #expect(changes == 1)
        #expect(initial === model.current)
        model.disable()
        #expect(store!.state === model.current)
        #expect(store!.state.phase == .ready)
        #expect(initial.phase == .loading)
        store = nil
        #expect(owner == nil)
        other.reset()
        model.reset()
        #expect(changes == 2)
        subscription.cancel()
    }

    @Test
    func refreshRecommendationsStaysLoadingWithoutFestivalData() async {
        let store = DataStore(
            festivalProfileStore: TestFixtures.festivalProfileStore(),
            userSettings: TestFixtures.userSettings(),
            loadInitialData: false
        )
        store.festivalData = .loading

        await store.refreshRecommendations(
            now: TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        )

        #expect(store.recommendationStore.state.phase == .loading)
        #expect(store.recommendationStore.state.eventIDs.isEmpty)
    }

    @Test
    func refreshRecommendationsPublishesTheRatedArtistsInProgramOrder() async {
        let profile = TestFixtures.festivalProfileStore()
        let first = TestFixtures.artist(id: 41)
        let second = TestFixtures.artist(id: 42)
        profile.setArtistRating(for: first, rating: 3)
        profile.setArtistRating(for: second, rating: 2)
        let store = DataStore(
            festivalProfileStore: profile,
            userSettings: TestFixtures.userSettings(),
            loadInitialData: false
        )
        store.festivalData = .success(
            TestFixtures.festivalData(events: [
                TestFixtures.event(
                    id: 902,
                    dayInJuly: 3,
                    timeAsString: "18:00",
                    stage: TestFixtures.stage(id: 18),
                    artist: first
                ),
                TestFixtures.event(
                    id: 903,
                    dayInJuly: 3,
                    timeAsString: "20:00",
                    stage: TestFixtures.stage(id: 19),
                    artist: second
                ),
            ])
        )

        await store.refreshRecommendations(
            now: TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        )

        let state = store.recommendationStore.state
        #expect(state.phase == .ready)
        #expect(state.eventIDs.map(\.intValue) == [902, 903])
    }
}
