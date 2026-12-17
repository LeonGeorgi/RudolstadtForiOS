import Foundation

protocol WatchSnapshotDataPersisting {
    func read() throws -> Data?
    func replaceAtomically(with data: Data) throws
}

struct FileWatchSnapshotPersistence: WatchSnapshotDataPersisting {
    let fileURL: URL
    var fileManager: FileManager = .default

    func read() throws -> Data? {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        return try Data(contentsOf: fileURL)
    }

    func replaceAtomically(with data: Data) throws {
        try fileManager.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL, options: .atomic)
    }
}

enum WatchSnapshotStorage {
    static let appGroupIdentifier = "group.de.leongeorgi.RudolstadtForiOS.watch"
    static let fileName = "confirmed-festival-snapshot-v1.lzfse"

    static func appGroupFileURL(
        fileManager: FileManager = .default
    ) -> URL? {
        fileManager.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        )?.appendingPathComponent(fileName, isDirectory: false)
    }
}

enum WatchSnapshotStorageError: Error {
    case appGroupUnavailable
}

struct UnavailableWatchSnapshotPersistence: WatchSnapshotDataPersisting {
    func read() throws -> Data? {
        throw WatchSnapshotStorageError.appGroupUnavailable
    }

    func replaceAtomically(with data: Data) throws {
        throw WatchSnapshotStorageError.appGroupUnavailable
    }
}

actor WatchSnapshotRepository {
    private let persistence: any WatchSnapshotDataPersisting
    private let validator: WatchSnapshotValidator
    private let freshnessPolicy: WatchSnapshotFreshnessPolicy
    private var state = WatchSnapshotState.loading
    private var hasReadStorage = false
    private var storedRevisionFloor: UInt64?

    init(
        persistence: any WatchSnapshotDataPersisting,
        expectedFestivalYear: Int,
        freshnessPolicy: WatchSnapshotFreshnessPolicy = WatchSnapshotFreshnessPolicy()
    ) {
        self.persistence = persistence
        self.validator = WatchSnapshotValidator(
            expectedFestivalYear: expectedFestivalYear
        )
        self.freshnessPolicy = freshnessPolicy
    }

    static func live(expectedFestivalYear: Int) -> WatchSnapshotRepository {
        guard let fileURL = WatchSnapshotStorage.appGroupFileURL() else {
            return WatchSnapshotRepository(
                persistence: UnavailableWatchSnapshotPersistence(),
                expectedFestivalYear: expectedFestivalYear
            )
        }
        return WatchSnapshotRepository(
            persistence: FileWatchSnapshotPersistence(fileURL: fileURL),
            expectedFestivalYear: expectedFestivalYear
        )
    }

    @discardableResult
    func load(now: Date = .now) -> WatchSnapshotState {
        do {
            let data = try persistence.read()
            hasReadStorage = true
            guard let data else {
                storedRevisionFloor = nil
                state = .unavailable(.noSnapshot)
                return state
            }
            let result = validator.inspect(data, currentRevision: nil)
            storedRevisionFloor = result.revisionFloor
            switch result.validation {
            case .accepted(let envelope):
                state = makeState(snapshot: envelope, now: now, diagnostic: nil)
            case .rejected(let rejection):
                state = rejection.unavailableState(invalidData: .corruptStoredSnapshot)
            }
        } catch {
            hasReadStorage = false
            retainSnapshot(on: .unavailable(.readFailure, diagnostic: .storageReadFailure))
        }
        return state
    }

    @discardableResult
    func ensureLoaded(now: Date = .now) -> WatchSnapshotState {
        hasReadStorage ? currentState(now: now) : load(now: now)
    }

    func currentState(now: Date = .now) -> WatchSnapshotState {
        guard let snapshot = state.snapshot else {
            return state
        }
        state = makeState(
            snapshot: snapshot,
            now: now,
            diagnostic: state.importDiagnostic
        )
        return state
    }

    func accept(
        _ data: Data,
        now: Date = .now
    ) -> WatchSnapshotAcceptance {
        if !hasReadStorage { load(now: now) }
        guard hasReadStorage else { return .storageUnavailable }

        switch validator.inspect(data, currentRevision: storedRevisionFloor).validation {
        case .accepted(let envelope):
            do {
                try persistence.replaceAtomically(with: data)
                storedRevisionFloor = envelope.revision
                state = makeState(snapshot: envelope, now: now, diagnostic: nil)
                return .stored(revision: envelope.revision)
            } catch {
                retainSnapshot(on: .unavailable(.persistenceFailure, diagnostic: .persistenceFailure))
                return .persistenceFailed
            }
        case .rejected(let rejection):
            switch rejection {
            case .duplicateRevision, .olderRevision:
                return .ignored(rejection)
            default:
                retainSnapshot(on: rejection.unavailableState(invalidData: .invalidIncomingSnapshot))
                return .rejected(rejection)
            }
        }
    }

    private func makeState(
        snapshot: WatchSnapshotEnvelope,
        now: Date,
        diagnostic: WatchSnapshotImportDiagnostic?
    ) -> WatchSnapshotState {
        let staleReasons = freshnessPolicy.staleReasons(for: snapshot, now: now)
        return WatchSnapshotState(
            snapshot: snapshot,
            availability: staleReasons.isEmpty ? .available : .stale(staleReasons),
            importDiagnostic: diagnostic
        )
    }

    private func retainSnapshot(on failure: WatchSnapshotState) {
        state = WatchSnapshotState(
            snapshot: state.snapshot,
            availability: state.snapshot == nil ? failure.availability : state.availability,
            importDiagnostic: failure.importDiagnostic)
    }
}

private extension WatchSnapshotState {
    static func unavailable(
        _ reason: WatchSnapshotUnavailableReason, diagnostic: WatchSnapshotImportDiagnostic? = nil
    ) -> Self {
        Self(snapshot: nil, availability: .unavailable(reason), importDiagnostic: diagnostic)
    }
}

private extension WatchSnapshotRejection {
    func unavailableState(invalidData: WatchSnapshotUnavailableReason) -> WatchSnapshotState {
        switch self {
        case .incompatibleSchema(let received, let supported):
            return .unavailable(
                .incompatibleStoredSchema(received: received, supported: supported),
                diagnostic: .incompatibleSchema(received: received, supported: supported))
        case .wrongFestivalYear(let received, let expected):
            return .unavailable(
                .wrongStoredFestivalYear(received: received, expected: expected),
                diagnostic: .wrongFestivalYear(received: received, expected: expected))
        case .disallowedEnvironment:
            return .unavailable(.disallowedStoredEnvironment, diagnostic: .disallowedEnvironment)
        case .payloadTooLarge:
            return .unavailable(invalidData, diagnostic: .payloadTooLarge)
        case .corrupt:
            return .unavailable(invalidData, diagnostic: .corrupt)
        case .invalidPayload(let issue):
            return .unavailable(invalidData, diagnostic: .invalidPayload(issue))
        case .duplicateRevision, .olderRevision:
            return .unavailable(invalidData)
        }
    }
}
