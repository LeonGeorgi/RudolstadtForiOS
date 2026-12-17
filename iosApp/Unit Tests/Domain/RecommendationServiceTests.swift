import Foundation
import RudolstadtCore
import Testing
@testable import Rudolstadt

struct RecommendationServiceTests {
    @Test
    func estimateEventDurationsUsesAtLeastOneHourWhenPossible() {
        let stage = TestFixtures.stage(id: 1, stageNumber: 1)
        let events = [
            concert(101, at: "10:00", stage: stage, artist: TestFixtures.artist(id: 1)),
            concert(102, at: "11:00", stage: stage, artist: TestFixtures.artist(id: 2)),
        ]

        let durations = makeService().estimateEventDurations(events: events)

        #expect(durations[101] == 60)
        #expect(durations[102] == 60)
    }

    @Test
    func estimateEventDurationsEndsBeforeNextStageEventForShortGap() {
        let stage = TestFixtures.stage(id: 2, stageNumber: 2)
        let events = [
            concert(103, at: "10:00", stage: stage, artist: TestFixtures.artist(id: 3)),
            concert(104, at: "10:45", stage: stage, artist: TestFixtures.artist(id: 4)),
        ]

        let durations = makeService().estimateEventDurations(events: events)

        #expect(durations[103] == 45)
        #expect(durations[104] == 60)
    }

    @Test
    func buildSnapshotReturnsNoRecommendationsWithoutPositiveRatings() {
        let snapshot = snapshotAtNoon(events: [
            concert(201, at: "18:00",
                stage: TestFixtures.stage(id: 2), artist: TestFixtures.artist(id: 21))
        ])

        #expect(snapshot.recommendedEventIds.isEmpty)
    }

    @Test
    func buildSnapshotDoesNotRecommendSavedArtistAgain() {
        let artist = TestFixtures.artist(id: 22)
        let stage = TestFixtures.stage(id: 3)
        let snapshot = snapshotAtNoon(events: [
            concert(301, at: "18:00", stage: stage, artist: artist),
            concert(302, at: "20:00", stage: stage, artist: artist),
        ], saved: [301], ratings: [22: 3])

        #expect(snapshot.recommendedEventIds.isEmpty)
    }

    @Test
    func buildSnapshotKeepsSingleBestEventPerArtist() {
        let artist = TestFixtures.artist(id: 23)
        let stage = TestFixtures.stage(id: 4)
        let snapshot = snapshotAtNoon(events: [
            concert(401, at: "18:00", stage: stage, artist: artist),
            concert(402, at: "20:00", stage: stage, artist: artist),
        ], ratings: [23: 2])

        #expect(snapshot.recommendedEventIds == [401])
    }

    @Test
    func buildSnapshotChoosesHigherRatedEventWhenEventsConflict() {
        let stage = TestFixtures.stage(id: 5)
        let snapshot = snapshotAtNoon(events: [
            concert(501, at: "18:00", stage: stage, artist: TestFixtures.artist(id: 24)),
            concert(502, at: "18:00", stage: stage, artist: TestFixtures.artist(id: 25)),
        ], ratings: [24: 3, 25: 1])

        #expect(snapshot.recommendedEventIds == [501])
    }

    @Test
    func buildSnapshotIgnoresPastEvents() {
        let stage = TestFixtures.stage(id: 6)
        let snapshot = snapshotAtNoon(events: [
            concert(601, at: "10:00", stage: stage, artist: TestFixtures.artist(id: 26)),
            concert(602, at: "18:00", stage: stage, artist: TestFixtures.artist(id: 27)),
        ], ratings: [26: 3, 27: 3])

        #expect(snapshot.recommendedEventIds == [602])
    }

    @Test
    func buildSnapshotIsStableForUnchangedInputs() {
        let festivalData = TestFixtures.festivalData(events: [
            concert(701, at: "18:00",
                stage: TestFixtures.stage(id: 7), artist: TestFixtures.artist(id: 28))
        ])
        let service = makeService()
        let now = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)

        let first = service.buildSnapshot(
            data: festivalData,
            profile: TestFixtures.profileState(ratings: [28: 2]),
            now: now
        )
        let second = service.buildSnapshot(
            data: festivalData,
            profile: TestFixtures.profileState(ratings: [28: 2]),
            now: now
        )

        #expect(first == second)
    }

    @Test
    func recommendationOrderDoesNotDependOnInputOrder() {
        let events = [
            concert(711, at: "20:00",
                stage: TestFixtures.stage(id: 71), artist: TestFixtures.artist(id: 72)),
            concert(712, at: "18:00",
                stage: TestFixtures.stage(id: 72), artist: TestFixtures.artist(id: 71)),
        ]
        let ratings = [71: 2, 72: 2]
        let forward = snapshotAtNoon(events: events, ratings: ratings)
        let reversed = snapshotAtNoon(events: events.reversed(), ratings: ratings)

        #expect(forward == reversed)
        #expect(forward.recommendedEventIds == [712, 711])
    }

    @Test
    func recommendedScheduleAlwaysKeepsSavedEvents() {
        let stage = TestFixtures.stage(id: 8)
        let savedPastEvent = concert(801, at: "10:00", stage: stage, artist: TestFixtures.artist(id: 31))
        let savedConflictingEvent = concert(802, at: "10:15",
            stage: stage, artist: TestFixtures.artist(id: 32))
        let snapshot = snapshotAtNoon(events: [savedPastEvent, savedConflictingEvent], saved: [801, 802])
        #expect(snapshot.recommendedEventIds.isEmpty)
    }

    @Test
    func recommendationsTreatAfterMidnightEventsAsPartOfPreviousFestivalDay() {
        let stage = TestFixtures.stage(id: 9)
        let beforeMidnight = concert(901, at: "23:30", stage: stage, artist: TestFixtures.artist(id: 33))
        let afterMidnight = concert(902, at: "00:30",
            stage: stage, artist: TestFixtures.artist(id: 34), dayInJuly: 4)
        let snapshot = snapshotAtNoon(
            events: [afterMidnight, beforeMidnight], saved: [901], ratings: [34: 3])

        #expect(beforeMidnight.festivalDay == 3)
        #expect(afterMidnight.festivalDay == 3)
        #expect(snapshot.recommendedEventIds.isEmpty)
    }

    @Test
    func recommendationsAccountForWalkingTimeAndArrivalBuffer() {
        let artist = TestFixtures.artist(id: 35)
        let savedEvent = concert(1001, at: "18:00",
            stage: TestFixtures.stage(id: 10), artist: TestFixtures.artist(id: 36))
        let sameStageCandidate = concert(1002, at: "19:02", stage: savedEvent.stage, artist: artist)
        let otherStageCandidate = concert(1003, at: "19:02",
            stage: TestFixtures.stage(id: 11), artist: artist)

        let walkingDistanceMatrix = StageWalkingDistanceMatrix(
            distancesByStageID: [10: [11: 160]]
        )
        let service = makeService(walkingDistanceMatrix: walkingDistanceMatrix)
        let sameStageSnapshot = service.buildSnapshot(
            data: TestFixtures.festivalData(events: [savedEvent, sameStageCandidate]),
            profile: TestFixtures.profileState(saved: [savedEvent.id], ratings: [35: 3]),
            now: TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        )
        let otherStageSnapshot = service.buildSnapshot(
            data: TestFixtures.festivalData(events: [savedEvent, otherStageCandidate]),
            profile: TestFixtures.profileState(saved: [savedEvent.id], ratings: [35: 3]),
            now: TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        )

        #expect(sameStageSnapshot.recommendedEventIds == [sameStageCandidate.id])
        #expect(otherStageSnapshot.recommendedEventIds.isEmpty)
    }

    @Test
    func defaultServiceUsesWalkingDistancesFromTheProvidedFestival() {
        let saved = concert(3001, at: "18:00",
            stage: TestFixtures.stage(id: 10), artist: TestFixtures.artist(id: 301))
        let candidate = concert(3002, at: "19:15",
            stage: TestFixtures.stage(id: 11), artist: TestFixtures.artist(id: 302))
        let data = TestFixtures.festivalData(events: [saved, candidate])
        let service = RecommendationService()
        let now = TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0)
        let coordinateEstimate = service.buildSnapshot(
            data: data, profile: TestFixtures.profileState(saved: [saved.id], ratings: [302: 3]), now: now
        )
        let withMatrix = TestFixtures.festivalData(events: [saved, candidate],
            walkingDistanceMatrix: StageWalkingDistanceMatrix(distancesByStageID: [10: [11: 1600]]))

        let knownRoute = service.buildSnapshot(
            data: withMatrix, profile: TestFixtures.profileState(saved: [saved.id], ratings: [302: 3]), now: now
        )

        #expect(coordinateEstimate.recommendedEventIds == [candidate.id])
        #expect(knownRoute.recommendedEventIds.isEmpty)
    }

    @Test
    func estimateEventDurationsCoversGapBoundaries() {
        let cases = [
            (gapMinutes: 20, expectedDuration: 20),
            (gapMinutes: 45, expectedDuration: 45),
            (gapMinutes: 60, expectedDuration: 60),
            (gapMinutes: 120, expectedDuration: 60),
            (gapMinutes: 180, expectedDuration: 90),
            (gapMinutes: 360, expectedDuration: 60),
        ]

        for (index, testCase) in cases.enumerated() {
            let stage = TestFixtures.stage(id: 20 + index)
            let start = concert(1100 + index * 2, at: "10:00",
                stage: stage, artist: TestFixtures.artist(id: 100 + index * 2))
            let nextMinutes = 10 * 60 + testCase.gapMinutes
            let nextTime = String(
                format: "%02d:%02d",
                nextMinutes / 60,
                nextMinutes % 60
            )
            let next = concert(start.id + 1, at: nextTime,
                stage: stage, artist: TestFixtures.artist(id: 101 + index * 2))

            let durations = makeService().estimateEventDurations(events: [next, start])

            #expect(
                durations[start.id] == testCase.expectedDuration,
                "Unexpected duration for a \(testCase.gapMinutes)-minute gap"
            )
        }
    }

    @Test
    func seededSchedulesPreserveRecommendationInvariants() {
        for seed in [7, 42, 2_026] {
            var generator = SeededGenerator(seed: UInt64(seed))
            let events = (0..<80).map { index in
                let artistID = generator.nextInt(upperBound: 30) + 1
                let day = generator.nextInt(upperBound: 4) + 3
                let minuteSlot = generator.nextInt(upperBound: 28)
                let minutes = 10 * 60 + minuteSlot * 30
                return TestFixtures.event(
                    id: seed * 1_000 + index,
                    dayInJuly: day,
                    timeAsString: String(format: "%02d:%02d", minutes / 60, minutes % 60),
                    stage: TestFixtures.stage(id: generator.nextInt(upperBound: 8) + 40),
                    artist: TestFixtures.artist(id: artistID)
                )
            }
            let ratings = Dictionary(uniqueKeysWithValues: (1...30).map { artistID in
                    (artistID, generator.nextInt(upperBound: 3) + 1)
                })
            let service = makeService()
            let now = TestFixtures.date(dayInJuly: 3, hour: 9, minute: 0)
            let data = TestFixtures.festivalData(events: events)
            let snapshot = service.buildSnapshot(
                data: data,
                profile: TestFixtures.profileState(ratings: ratings),
                now: now
            )
            let recommendedEvents = snapshot.recommendedEventIds.compactMap { id in
                events.first(where: { $0.id == id })
            }
            let transitionEvaluator = TransferEstimator(stages: data.stages, matrix: .empty)

            #expect(recommendedEvents.count == snapshot.recommendedEventIds.count)
            #expect(Set(recommendedEvents.map(\.artist.id)).count == recommendedEvents.count)
            #expect(recommendedEvents.allSatisfy { event in
                    event.startDate.map { $0 >= now } ?? false
                })
            for firstIndex in recommendedEvents.indices {
                for secondIndex in recommendedEvents.indices where secondIndex > firstIndex {
                    let first = recommendedEvents[firstIndex]
                    let second = recommendedEvents[secondIndex]
                    #expect(!transitionEvaluator.assess(
                            first: first,
                            firstDurationMinutes:
                                snapshot.estimatedEventDurations[first.id] ?? 60,
                            second: second,
                            secondDurationMinutes:
                                snapshot.estimatedEventDurations[second.id] ?? 60,
                            policy: .companion.recommendation
                        ).isConflict)
                }
            }
        }
    }

    private func concert(
        _ id: Int, at time: String, stage: Stage, artist: Artist, dayInJuly: Int = 3
    ) -> Event {
        TestFixtures.event(id: id, dayInJuly: dayInJuly, timeAsString: time, stage: stage, artist: artist)
    }

    private func snapshotAtNoon(
        events: [Event], saved: [Int] = [], ratings: [Int: Int] = [:]
    ) -> RecommendationSnapshot {
        makeService().buildSnapshot(
            data: TestFixtures.festivalData(events: events), profile: TestFixtures.profileState(saved: saved, ratings: ratings),
            now: TestFixtures.date(dayInJuly: 3, hour: 12, minute: 0))
    }

    private func makeService(
        walkingDistanceMatrix: StageWalkingDistanceMatrix = .empty
    ) -> RecommendationService {
        RecommendationService(walkingDistanceMatrix: walkingDistanceMatrix)
    }
}

private struct SeededGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func nextInt(upperBound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int(state % UInt64(upperBound))
    }
}
