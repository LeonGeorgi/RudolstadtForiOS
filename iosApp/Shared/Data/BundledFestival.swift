import Foundation

enum BundledFestival: FestivalDataProviding {
    case archive(Int)
    case ludwigsburg

    private var resources: [String] {
        switch self {
        case .archive(let year): ["\(year)_archive", "\(year)_rudolstadt_data"]
        case .ludwigsburg: ["ludwigsburg_2026"]
        }
    }

    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        for name in resources {
            guard let url = Bundle.main.url(forResource: name, withExtension: "json")
                ?? Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "FestivalBackup")
            else { continue }
            do { return .loaded(try decode(Data(contentsOf: url))) } catch { return .unparsable }
        }
        return .notFound
    }

    func decode(_ data: Data) throws -> FestivalProgramInput {
        let json = String(decoding: data, as: UTF8.self)
        let fold = KotlinCore.foldProgramText
        switch self {
        case .archive(let year):
            let result = try KotlinCore.bridge.convertArchive(sourceJSON: json, year: Int32(year), fold: fold)
            guard let program = result.program else {
                switch result.error {
                case "wrongYear": throw ArchiveError.wrongYear
                case "unsupportedSchema": throw ArchiveError.unsupportedSchema
                default: throw FestivalLoadingError.invalidSnapshot
                }
            }
            return try program.sourceInput(curated: false)
        case .ludwigsburg:
            let result = try KotlinCore.bridge.convertLudwigsburg(sourceJSON: json, fold: fold)
            guard let program = result.program, program.sitePlan != nil else {
                throw FestivalLoadingError.invalidSnapshot
            }
            return try program.sourceInput(festivalID: "ludwigsburg", curated: false)
        }
    }

    enum ArchiveError: Error { case unsupportedSchema, wrongYear }
}
