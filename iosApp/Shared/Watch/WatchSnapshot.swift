import Foundation
import RudolstadtCore

enum WatchSnapshotTransport {
    static let applicationContextKey = "festivalSnapshot"
}

enum WatchSnapshotEnvironment: String, Codable, Equatable, Sendable {
    case production
    case preview
    case test
    case screenshot
}

enum WatchFestivalDataSource: String, Codable, Equatable, Sendable {
    case remote
    case cache
    case staleCache
    case bundledBackup
}

enum WatchSnapshotAvailabilityState: String, Codable, Equatable, Sendable {
    case available
    case loading
    case failed
    case unavailable
}

struct WatchSnapshotFreshness: Codable, Equatable, Sendable {
    let festivalDataSource: WatchFestivalDataSource
    let festivalDataUpdatedAt: Date?
    let refreshCheckedAt: Date?
    let profileCloudRefreshedAt: Date?
    let recommendationsGeneratedAt: Date?
}

struct WatchRecommendationSnapshot: Codable, Equatable, Sendable {
    let state: WatchSnapshotAvailabilityState
    let generatedAt: Date?
    let orderedEventIDs: [Int]
}

struct WatchFriendSnapshot: Codable, Equatable, Sendable {
    let state: WatchSnapshotAvailabilityState
    let updatedAt: Date?
}

struct WatchEventSnapshot: Codable, Equatable, Identifiable, Sendable {
    let id: Int
    let artistID: Int
    let artistName: String
    let stageID: Int
    let stageNumber: Int?
    let stageNameGerman: String
    let stageNameEnglish: String
    let festivalDay: Int
    let startDate: Date
    let endDate: Date
    let isSaved: Bool
    let hasPositiveRating: Bool
    let recommendationRank: Int?
    let friendSaveCount: Int?
}

enum WatchPlanTransitionStatus: String, Codable, Equatable, Sendable {
    case comfortable
    case tight
    case impossible
    case unknown
}

enum WatchTransferCertainty: String, Codable, Equatable, Sendable {
    case known
    case estimated
    case unknown
}

struct WatchPlanTransitionSnapshot: Codable, Equatable, Sendable {
    let fromEventID: Int
    let toEventID: Int
    let status: WatchPlanTransitionStatus
    let walkingMinutes: Int?
    let projectedLatenessMinutes: Int?
    let certainty: WatchTransferCertainty
}

struct WatchPlanOverlapSnapshot: Codable, Equatable, Sendable {
    let firstEventID: Int
    let secondEventID: Int
    let overlapMinutes: Int
}

struct WatchUnplacedEventSnapshot: Codable, Equatable, Identifiable, Sendable {
    let id: Int
    let artistName: String
    let stageNameGerman: String
    let stageNameEnglish: String
    let knownDay: Date?
}

struct WatchFestivalSnapshot: Codable, Equatable, Sendable {
    let events: [WatchEventSnapshot]
    let missingSavedEventCount: Int?
    let recommendations: WatchRecommendationSnapshot
    let friends: WatchFriendSnapshot
    let planTransitions: [WatchPlanTransitionSnapshot]
    let planOverlaps: [WatchPlanOverlapSnapshot]
    let unplacedSavedEvents: [WatchUnplacedEventSnapshot]?
    let hasIncompleteProgram: Bool?

    init(
        events: [WatchEventSnapshot],
        missingSavedEventCount: Int? = nil,
        recommendations: WatchRecommendationSnapshot,
        friends: WatchFriendSnapshot,
        planTransitions: [WatchPlanTransitionSnapshot],
        planOverlaps: [WatchPlanOverlapSnapshot],
        unplacedSavedEvents: [WatchUnplacedEventSnapshot]? = nil,
        hasIncompleteProgram: Bool? = nil
    ) {
        self.events = events
        self.missingSavedEventCount = missingSavedEventCount
        self.recommendations = recommendations
        self.friends = friends
        self.planTransitions = planTransitions
        self.planOverlaps = planOverlaps
        self.unplacedSavedEvents = unplacedSavedEvents
        self.hasIncompleteProgram = hasIncompleteProgram
    }
}

struct WatchSnapshotEnvelope: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let festivalYear: Int
    let revision: UInt64
    let generatedAt: Date
    let environment: WatchSnapshotEnvironment
    let freshness: WatchSnapshotFreshness
    let payload: WatchFestivalSnapshot
}
