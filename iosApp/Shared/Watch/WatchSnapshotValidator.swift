import Foundation

enum WatchSnapshotPayloadIssue: Equatable, Sendable {
    case duplicateEventID(Int)
    case invalidEventDates(Int)
    case invalidPlanContract
    case invalidRecommendationContract
    case invalidFriendContract
    case invalidTransitionReference
    case invalidOverlapReference
}

enum WatchSnapshotRejection: Equatable, Sendable {
    case payloadTooLarge
    case corrupt
    case incompatibleSchema(received: Int, supported: Int)
    case wrongFestivalYear(received: Int, expected: Int)
    case disallowedEnvironment(String)
    case duplicateRevision(UInt64)
    case olderRevision(received: UInt64, current: UInt64)
    case invalidPayload(WatchSnapshotPayloadIssue)
}

enum WatchSnapshotValidation: Equatable, Sendable {
    case accepted(WatchSnapshotEnvelope)
    case rejected(WatchSnapshotRejection)
}

struct WatchSnapshotValidator: Sendable {
    let expectedFestivalYear: Int
    let supportedSchemaVersion: Int
    let expectedEnvironment: WatchSnapshotEnvironment
    let codec: WatchSnapshotCodec

    init(
        expectedFestivalYear: Int,
        supportedSchemaVersion: Int = WatchSnapshotEnvelope.currentSchemaVersion,
        expectedEnvironment: WatchSnapshotEnvironment = .production,
        codec: WatchSnapshotCodec = WatchSnapshotCodec()
    ) {
        self.expectedFestivalYear = expectedFestivalYear
        self.supportedSchemaVersion = supportedSchemaVersion
        self.expectedEnvironment = expectedEnvironment
        self.codec = codec
    }

    func inspect(_ data: Data, currentRevision: UInt64?)
        -> (validation: WatchSnapshotValidation, revisionFloor: UInt64?)
    {
        let document: WatchSnapshotCodec.Document
        do {
            document = try codec.open(data)
        } catch is WatchSnapshotCodecError {
            return (.rejected(.payloadTooLarge), nil)
        } catch {
            return (.rejected(.corrupt), nil)
        }

        // Even an unreadable payload can have a newer revision for this festival and environment.
        let header = document.header
        let matches = header.festivalYear == expectedFestivalYear && header.environment == expectedEnvironment.rawValue
        return (validate(document, currentRevision: currentRevision), matches ? header.revision : nil)
    }

    private func validate(_ document: WatchSnapshotCodec.Document, currentRevision: UInt64?)
        -> WatchSnapshotValidation
    {
        let header = document.header
        guard header.schemaVersion == supportedSchemaVersion else {
            return .rejected(.incompatibleSchema(
                received: header.schemaVersion,
                supported: supportedSchemaVersion
            ))
        }
        guard header.festivalYear == expectedFestivalYear else {
            return .rejected(.wrongFestivalYear(
                received: header.festivalYear,
                expected: expectedFestivalYear
            ))
        }
        guard header.environment == expectedEnvironment.rawValue else {
            return .rejected(.disallowedEnvironment(header.environment))
        }
        if let currentRevision {
            if header.revision == currentRevision {
                return .rejected(.duplicateRevision(header.revision))
            }
            if header.revision < currentRevision {
                return .rejected(.olderRevision(
                    received: header.revision,
                    current: currentRevision
                ))
            }
        }

        guard let envelope = try? document.envelope() else { return .rejected(.corrupt) }
        if let issue = payloadIssue(in: envelope.payload) {
            return .rejected(.invalidPayload(issue))
        }
        return .accepted(envelope)
    }

    private func payloadIssue(
        in payload: WatchFestivalSnapshot
    ) -> WatchSnapshotPayloadIssue? {
        var eventIDs = Set<Int>()
        for event in payload.events {
            guard eventIDs.insert(event.id).inserted else {
                return .duplicateEventID(event.id)
            }
            guard event.startDate < event.endDate else {
                return .invalidEventDates(event.id)
            }
        }

        if let unplaced = payload.unplacedSavedEvents, !unplaced.isEmpty {
            guard payload.hasIncompleteProgram == true,
                (payload.missingSavedEventCount ?? 0) >= unplaced.count
            else {
                return .invalidPlanContract
            }
        }
        var unplacedIDs = Set<Int>()
        for event in payload.unplacedSavedEvents ?? [] {
            guard event.id > 0, !eventIDs.contains(event.id), unplacedIDs.insert(event.id).inserted
            else {
                return .duplicateEventID(event.id)
            }
            if let day = event.knownDay {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = FestivalConfiguration.timeZone
                guard calendar.component(.year, from: day) == expectedFestivalYear else {
                    return .invalidEventDates(event.id)
                }
            }
        }

        if payload.missingSavedEventCount.map({ $0 < 0 }) == true {
            return .invalidPlanContract
        }

        let recommendedIDs = payload.recommendations.orderedEventIDs
        let recommendedIDSet = Set(recommendedIDs)
        let rankedEvents = payload.events.compactMap { event -> (Int, Int)? in
            event.recommendationRank.map { (event.id, $0) }
        }
        switch payload.recommendations.state {
        case .available:
            guard recommendedIDSet.count == recommendedIDs.count,
                  recommendedIDSet.isSubset(of: eventIDs),
                  rankedEvents.count == recommendedIDs.count,
                  rankedEvents.allSatisfy({ eventID, rank in
                      recommendedIDs.indices.contains(rank)
                          && recommendedIDs[rank] == eventID
                  })
            else {
                return .invalidRecommendationContract
            }
        case .loading, .failed, .unavailable:
            guard recommendedIDs.isEmpty, rankedEvents.isEmpty else {
                return .invalidRecommendationContract
            }
        }

        switch payload.friends.state {
        case .available:
            guard payload.events.allSatisfy({ event in
                event.friendSaveCount.map { $0 >= 0 } == true
            }) else {
                return .invalidFriendContract
            }
        case .loading, .failed, .unavailable:
            guard payload.events.allSatisfy({ $0.friendSaveCount == nil }) else {
                return .invalidFriendContract
            }
        }

        for transition in payload.planTransitions {
            guard eventIDs.contains(transition.fromEventID),
                  eventIDs.contains(transition.toEventID),
                  transition.fromEventID != transition.toEventID,
                  transition.walkingMinutes.map({ $0 >= 0 }) ?? true,
                  transition.projectedLatenessMinutes.map({ $0 >= 0 }) ?? true
            else {
                return .invalidTransitionReference
            }
        }

        for overlap in payload.planOverlaps {
            guard eventIDs.contains(overlap.firstEventID),
                  eventIDs.contains(overlap.secondEventID),
                  overlap.firstEventID != overlap.secondEventID,
                  overlap.overlapMinutes > 0
            else {
                return .invalidOverlapReference
            }
        }
        return nil
    }
}
