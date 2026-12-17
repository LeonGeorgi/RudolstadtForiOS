import Foundation
import RudolstadtCore

enum WatchSnapshotStaleReason: String, Equatable, Sendable {
    case fallbackFestivalData
    case festivalDataAgeUnknown
    case festivalDataTooOld
    case recommendationsAgeUnknown
    case recommendationsTooOld
    case friendDataAgeUnknown
    case friendDataTooOld
    case snapshotTooOld
    case timestampInFuture
}

struct WatchSnapshotFreshnessPolicy: Equatable, Sendable {
    var maximumFestivalDataAge: TimeInterval = 3 * 60 * 60
    var maximumRecommendationAge: TimeInterval = 24 * 60 * 60
    var maximumFriendDataAge: TimeInterval = 24 * 60 * 60
    var maximumSnapshotAge: TimeInterval = 24 * 60 * 60
    var maximumClockSkew: TimeInterval = 5 * 60

    var core: PlanFreshnessPolicy {
        PlanFreshnessPolicy(
            maximumFestivalDataAge: maximumFestivalDataAge,
            maximumRecommendationAge: maximumRecommendationAge,
            maximumFriendDataAge: maximumFriendDataAge,
            maximumSnapshotAge: maximumSnapshotAge, maximumClockSkew: maximumClockSkew)
    }
    func staleReasons(for envelope: WatchSnapshotEnvelope, now: Date) -> [WatchSnapshotStaleReason]
    {
        core.staleReasons(
            input: envelope.coreFreshness, now: now.timeIntervalSince1970, scheduleOnly: false
        )
        .compactMap(WatchSnapshotStaleReason.init(rawValue:))
    }
}

enum WatchSnapshotUnavailableReason: Equatable, Sendable {
    case noSnapshot
    case corruptStoredSnapshot
    case invalidIncomingSnapshot
    case incompatibleStoredSchema(received: Int, supported: Int)
    case wrongStoredFestivalYear(received: Int, expected: Int)
    case disallowedStoredEnvironment
    case readFailure
    case persistenceFailure

    var isIncompatible: Bool {
        switch self {
        case .incompatibleStoredSchema, .wrongStoredFestivalYear, .disallowedStoredEnvironment: true
        case .noSnapshot, .corruptStoredSnapshot, .invalidIncomingSnapshot, .readFailure, .persistenceFailure: false
        }
    }

    var systemImage: String {
        isIncompatible ? "exclamationmark.triangle" : "iphone.and.arrow.forward"
    }
}

enum WatchSnapshotAvailability: Equatable, Sendable {
    case loading
    case unavailable(WatchSnapshotUnavailableReason)
    case available
    case stale([WatchSnapshotStaleReason])
}

enum WatchSnapshotImportDiagnostic: Equatable, Sendable {
    case payloadTooLarge
    case corrupt
    case incompatibleSchema(received: Int, supported: Int)
    case wrongFestivalYear(received: Int, expected: Int)
    case disallowedEnvironment
    case invalidPayload(WatchSnapshotPayloadIssue)
    case storageReadFailure
    case persistenceFailure
}

struct WatchSnapshotState: Equatable, Sendable {
    let snapshot: WatchSnapshotEnvelope?
    let availability: WatchSnapshotAvailability
    let importDiagnostic: WatchSnapshotImportDiagnostic?

    var isShowingRetainedSnapshotAfterFailedImport: Bool {
        guard snapshot != nil else {
            return false
        }
        switch importDiagnostic {
        case .payloadTooLarge, .corrupt, .invalidPayload, .storageReadFailure,
             .persistenceFailure:
            return true
        case .none, .incompatibleSchema, .wrongFestivalYear,
             .disallowedEnvironment:
            return false
        }
    }

    static let loading = WatchSnapshotState(
        snapshot: nil,
        availability: .loading,
        importDiagnostic: nil
    )
}

enum WatchSnapshotAcceptance: Equatable, Sendable {
    case stored(revision: UInt64)
    case ignored(WatchSnapshotRejection)
    case rejected(WatchSnapshotRejection)
    case storageUnavailable
    case persistenceFailed
}
