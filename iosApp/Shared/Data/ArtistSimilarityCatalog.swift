import Foundation
import OSLog
import RudolstadtCore

typealias ArtistSimilarityCatalog = ProgramSimilarityCatalog

extension ProgramSimilarityCatalog: @unchecked @retroactive Sendable {
    static let bundled = loadBundled()

    func similarArtists(
        to artist: Artist, among availableArtists: [Artist], festivalYear: Int, limit: Int = 5
    ) -> [Artist] {
        matchingYear(festivalYear)?
            .similarArtists(id: artist.artistID, artists: availableArtists, limit: Int32(limit)) ?? []
    }

    func matchingYear(_ year: Int) -> ProgramSimilarityCatalog? {
        festivalYear == year ? self : nil
    }

    private static func loadBundled() -> ArtistSimilarityCatalog {
        let empty = ArtistSimilarityCatalog(
            festivalYear: Int32(FestivalConfiguration.year), similarArtistIDsByArtistID: [:])
        guard let files = FestivalMetadata.companion.current.artistFiles,
            let url = Bundle.main.url(forResource: files.similarities, withExtension: "json")
        else {
            AppLog.data.error("Missing bundled artist similarities")
            return empty
        }
        do {
            return try companion.decode(source: String(contentsOf: url, encoding: .utf8))
        } catch {
            AppLog.data.error("Could not decode bundled artist similarities: \(error.localizedDescription)")
            return empty
        }
    }
}
