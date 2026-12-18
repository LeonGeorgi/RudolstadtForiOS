import Foundation
import RudolstadtCore

extension FestivalDefinition {
    var bundledProgramURL: URL? {
        for name in programResources {
            if let url = DataLoader.bundledJSONURL(resourceName: name) { return url }
        }
        return nil
    }
}

struct BundledFestival: FestivalDataProviding {
    let definition: FestivalMetadata

    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        guard let url = definition.bundledProgramURL else { return .notFound }
        do { return .loaded(try decode(Data(contentsOf: url))) } catch { return .unparsable }
    }

    func decode(_ data: Data) throws -> FestivalProgramInput {
        let result = try BundledSources(fold: KotlinCore.foldProgramText).decode(
            edition: definition, source: String(decoding: data, as: UTF8.self))
        guard let program = result.program else {
            switch result.error {
            case "wrongYear": throw ArchiveError.wrongYear
            case "unsupportedSchema": throw ArchiveError.unsupportedSchema
            default: throw FestivalLoadingError.invalidSnapshot
            }
        }
        return try program.sourceInput(festivalID: definition.festival.festivalID, curated: false)
    }

    enum ArchiveError: Error { case unsupportedSchema, wrongYear }
}
