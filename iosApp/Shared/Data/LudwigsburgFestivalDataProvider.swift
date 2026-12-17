import Foundation

/// Experimental, immutable snapshot. It owns no Rudolstadt cache or curated data.
struct LudwigsburgFestivalDataProvider: FestivalDataProviding {
    private let bundle: Bundle

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        guard let url = snapshotURL else { return .notFound }
        do { return .loaded(try Self.decode(Data(contentsOf: url))) } catch { return .unparsable }
    }

    private var snapshotURL: URL? {
        bundle.url(forResource: "ludwigsburg_2026", withExtension: "json")
            ?? bundle.url(
                forResource: "ludwigsburg_2026", withExtension: "json",
                subdirectory: "FestivalBackup")
    }

    static func decode(_ data: Data) throws -> FestivalProgramInput {
        let result = try KotlinCore.bridge.convertLudwigsburg(
            sourceJSON: String(decoding: data, as: UTF8.self), fold: KotlinCore.foldProgramText)
        guard let program = result.program else { throw SnapshotError.invalidData }
        guard program.sitePlan != nil else { throw SnapshotError.invalidData }
        return try program.sourceInput(festivalID: "ludwigsburg", curated: false)
    }

    enum SnapshotError: Error { case unavailable, invalidData }

}
