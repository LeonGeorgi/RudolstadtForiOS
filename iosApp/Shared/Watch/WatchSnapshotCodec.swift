import Foundation

enum WatchSnapshotCodecError: Error, Equatable {
    case payloadTooLarge(actualByteCount: Int, maximumByteCount: Int)
}

struct WatchSnapshotCodec: Sendable {
    static let defaultMaximumEncodedByteCount = 60_000
    static let defaultMaximumDecodedByteCount = 5_000_000

    let maximumEncodedByteCount: Int
    let maximumDecodedByteCount: Int

    init(
        maximumEncodedByteCount: Int = Self.defaultMaximumEncodedByteCount,
        maximumDecodedByteCount: Int = Self.defaultMaximumDecodedByteCount
    ) {
        self.maximumEncodedByteCount = max(1, maximumEncodedByteCount)
        self.maximumDecodedByteCount = max(1, maximumDecodedByteCount)
    }

    func encode(_ envelope: WatchSnapshotEnvelope) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        let decodedData = try encoder.encode(envelope)
        try checkSize(of: decodedData, limit: maximumDecodedByteCount)
        let encodedData = try (decodedData as NSData).compressed(using: .lzfse) as Data
        try checkSize(of: encodedData, limit: maximumEncodedByteCount)
        return encodedData
    }

    struct Document {
        let header: WatchSnapshotHeader
        fileprivate let json: Data

        func envelope() throws -> WatchSnapshotEnvelope {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .millisecondsSince1970
            return try decoder.decode(WatchSnapshotEnvelope.self, from: json)
        }
    }

    func open(_ data: Data) throws -> Document {
        try checkSize(of: data, limit: maximumEncodedByteCount)
        let json = try (data as NSData).decompressed(using: .lzfse) as Data
        try checkSize(of: json, limit: maximumDecodedByteCount)
        return Document(header: try JSONDecoder().decode(WatchSnapshotHeader.self, from: json), json: json)
    }

    func decode(_ data: Data) throws -> WatchSnapshotEnvelope { try open(data).envelope() }

    private func checkSize(of data: Data, limit: Int) throws {
        guard data.count <= limit else {
            throw WatchSnapshotCodecError.payloadTooLarge(
                actualByteCount: data.count, maximumByteCount: limit)
        }
    }
}

struct WatchSnapshotHeader: Decodable, Equatable, Sendable {
    let schemaVersion: Int
    let festivalYear: Int
    let revision: UInt64
    let environment: String
}
