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
    private enum LoadDisposition: Equatable {
        case notLoaded
        case ready
        case readFailed
    }

    private let persistence: any WatchSnapshotDataPersisting
    private let validator: WatchSnapshotValidator
    private let freshnessPolicy: WatchSnapshotFreshnessPolicy
    private var state = WatchSnapshotState.loading
    private var loadDisposition = LoadDisposition.notLoaded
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
            guard let data = try persistence.read() else {
                loadDisposition = .ready
                storedRevisionFloor = nil
                state = WatchSnapshotState(
                    snapshot: nil,
                    availability: .unavailable(.noSnapshot),
                    importDiagnostic: nil
                )
                return state
            }
            loadDisposition = .ready
            storedRevisionFloor = revisionFloor(in: data)
            switch validator.validate(data, currentRevision: nil) {
            case .accepted(let envelope):
                storedRevisionFloor = envelope.revision
                state = makeState(snapshot: envelope, now: now, diagnostic: nil)
            case .rejected(let rejection):
                state = WatchSnapshotState(
                    snapshot: nil,
                    availability: .unavailable(unavailableReason(for: rejection)),
                    importDiagnostic: diagnostic(for: rejection)
                )
            }
        } catch {
            loadDisposition = .readFailed
            state = stateAfterImportFailure(
                diagnostic: .storageReadFailure,
                fallbackAvailability: .unavailable(.readFailure)
            )
        }
        return state
    }

    @discardableResult
    func ensureLoaded(now: Date = .now) -> WatchSnapshotState {
        switch loadDisposition {
        case .notLoaded, .readFailed:
            return load(now: now)
        case .ready:
            return currentState(now: now)
        }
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
        if loadDisposition != .ready {
            _ = load(now: now)
        }
        guard loadDisposition == .ready else {
            state = stateAfterImportFailure(
                diagnostic: .storageReadFailure,
                fallbackAvailability: .unavailable(.readFailure)
            )
            return .storageUnavailable
        }

        let validation = validator.validate(
            data,
            currentRevision: maxRevision(
                state.snapshot?.revision,
                storedRevisionFloor
            )
        )
        switch validation {
        case .accepted(let envelope):
            do {
                try persistence.replaceAtomically(with: data)
                storedRevisionFloor = envelope.revision
                state = makeState(snapshot: envelope, now: now, diagnostic: nil)
                return .stored(revision: envelope.revision)
            } catch {
                state = stateAfterImportFailure(
                    diagnostic: .persistenceFailure,
                    fallbackAvailability: .unavailable(.persistenceFailure)
                )
                return .persistenceFailed
            }
        case .rejected(let rejection):
            switch rejection {
            case .duplicateRevision, .olderRevision:
                return .ignored(rejection)
            default:
                state = stateAfterImportFailure(
                    diagnostic: diagnostic(for: rejection),
                    fallbackAvailability: .unavailable(
                        incomingUnavailableReason(for: rejection)
                    )
                )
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

    private func stateAfterImportFailure(
        diagnostic: WatchSnapshotImportDiagnostic?,
        fallbackAvailability: WatchSnapshotAvailability
    ) -> WatchSnapshotState {
        WatchSnapshotState(
            snapshot: state.snapshot,
            availability: state.snapshot == nil ? fallbackAvailability : state.availability,
            importDiagnostic: diagnostic
        )
    }

    private func unavailableReason(
        for rejection: WatchSnapshotRejection
    ) -> WatchSnapshotUnavailableReason {
        switch rejection {
        case .incompatibleSchema(let received, let supported):
            return .incompatibleStoredSchema(
                received: received,
                supported: supported
            )
        case .wrongFestivalYear(let received, let expected):
            return .wrongStoredFestivalYear(received: received, expected: expected)
        case .disallowedEnvironment:
            return .disallowedStoredEnvironment
        case .payloadTooLarge, .corrupt, .invalidPayload, .duplicateRevision,
             .olderRevision:
            return .corruptStoredSnapshot
        }
    }

    private func incomingUnavailableReason(
        for rejection: WatchSnapshotRejection
    ) -> WatchSnapshotUnavailableReason {
        switch rejection {
        case .incompatibleSchema(let received, let supported):
            return .incompatibleStoredSchema(
                received: received,
                supported: supported
            )
        case .wrongFestivalYear(let received, let expected):
            return .wrongStoredFestivalYear(received: received, expected: expected)
        case .disallowedEnvironment:
            return .disallowedStoredEnvironment
        case .payloadTooLarge, .corrupt, .invalidPayload, .duplicateRevision,
             .olderRevision:
            return .invalidIncomingSnapshot
        }
    }

    private func revisionFloor(in data: Data) -> UInt64? {
        guard let header = try? WatchSnapshotCodec().decodeHeader(data),
              header.festivalYear == validator.expectedFestivalYear,
              header.environment == validator.expectedEnvironment.rawValue
        else {
            return nil
        }
        return header.revision
    }

    private func maxRevision(_ first: UInt64?, _ second: UInt64?) -> UInt64? {
        switch (first, second) {
        case (.some(let first), .some(let second)):
            return max(first, second)
        case (.some(let revision), .none), (.none, .some(let revision)):
            return revision
        case (.none, .none):
            return nil
        }
    }

    private func diagnostic(
        for rejection: WatchSnapshotRejection
    ) -> WatchSnapshotImportDiagnostic? {
        switch rejection {
        case .payloadTooLarge:
            return .payloadTooLarge
        case .corrupt:
            return .corrupt
        case .incompatibleSchema(let received, let supported):
            return .incompatibleSchema(received: received, supported: supported)
        case .wrongFestivalYear(let received, let expected):
            return .wrongFestivalYear(received: received, expected: expected)
        case .disallowedEnvironment:
            return .disallowedEnvironment
        case .invalidPayload(let issue):
            return .invalidPayload(issue)
        case .duplicateRevision, .olderRevision:
            return nil
        }
    }
}
