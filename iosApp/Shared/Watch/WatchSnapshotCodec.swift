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
        try checkDecodedSize(of: decodedData)
        let encodedData = try (decodedData as NSData).compressed(using: .lzfse) as Data
        try checkEncodedSize(of: encodedData)
        return encodedData
    }

    func decode(_ data: Data) throws -> WatchSnapshotEnvelope {
        let decodedData = try decodedData(from: data)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return try decoder.decode(WatchSnapshotEnvelope.self, from: decodedData)
    }

    func decodeHeader(_ data: Data) throws -> WatchSnapshotHeader {
        let decodedData = try decodedData(from: data)
        return try JSONDecoder().decode(WatchSnapshotHeader.self, from: decodedData)
    }

    private func decodedData(from encodedData: Data) throws -> Data {
        try checkEncodedSize(of: encodedData)
        let decodedData = try (encodedData as NSData).decompressed(using: .lzfse) as Data
        try checkDecodedSize(of: decodedData)
        return decodedData
    }

    private func checkEncodedSize(of data: Data) throws {
        guard data.count <= maximumEncodedByteCount else {
            throw WatchSnapshotCodecError.payloadTooLarge(
                actualByteCount: data.count,
                maximumByteCount: maximumEncodedByteCount
            )
        }
    }

    private func checkDecodedSize(of data: Data) throws {
        guard data.count <= maximumDecodedByteCount else {
            throw WatchSnapshotCodecError.payloadTooLarge(
                actualByteCount: data.count,
                maximumByteCount: maximumDecodedByteCount
            )
        }
    }
}

struct WatchSnapshotHeader: Decodable, Equatable, Sendable {
    let schemaVersion: Int
    let festivalYear: Int
    let revision: UInt64
    let environment: String
}
