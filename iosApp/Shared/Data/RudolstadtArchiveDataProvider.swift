import Foundation

/// An immutable, bundled copy of an official festival export or app release.
/// It never reads or writes the active program's cache or curated resources.
struct RudolstadtArchiveDataProvider: FestivalDataProviding {
    let year: Int
    private let bundle: Bundle

    init(year: Int, bundle: Bundle = .main) {
        self.year = year
        self.bundle = bundle
    }

    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        guard let url = snapshotURL else { return .notFound }
        do {
            return .loaded(try Self.decode(Data(contentsOf: url), year: year))
        } catch {
            return .unparsable
        }
    }

    private var snapshotURL: URL? {
        for name in ["\(year)_archive", "\(year)_rudolstadt_data"] {
            if let url = bundle.url(forResource: name, withExtension: "json")
                ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "FestivalBackup") {
                return url
            }
        }
        return nil
    }

    static func decode(_ data: Data, year: Int) throws -> FestivalProgramInput {
        let result = try KotlinCore.bridge.convertArchive(
            sourceJSON: String(decoding: data, as: UTF8.self), year: Int32(year),
            fold: KotlinCore.foldProgramText)
        guard let program = result.program else {
            switch result.error {
            case "wrongYear": throw ArchiveError.wrongYear
            case "unsupportedSchema": throw ArchiveError.unsupportedSchema
            default: throw ArchiveError.invalidData
            }
        }
        return try program.sourceInput(festivalID: "rudolstadt", curated: false)
    }

    enum ArchiveError: Error {
        case unavailable, unsupportedSchema, wrongYear, invalidData
    }
}
