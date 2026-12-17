import Foundation
import OSLog
import RudolstadtCore

typealias ArtistLinks = CuratedArtistLinks
extension CuratedArtistLinks: @unchecked @retroactive Sendable {
    var appleMusicPreviewReference: AppleMusicCatalogReference? {
        MediaLinks.shared.previewReference(
            links: self,
            parse: { value in
                URL(string: value).map(MediaURLParts.init)
            })
    }
}

extension ProgramArtist {
    var musicLinks: ArtistLinks? {
        let spotify = linkURL("spotify")?.absoluteString
        let apple = linkURL("appleMusic")?.absoluteString
        guard spotify != nil || apple != nil else { return nil }
        return ArtistLinks(spotifyURL: spotify, appleMusicURL: apple,
            preview: content.previewKind, previewURL: content.previewURL)
    }
}

func normalizeArtistLinkKey(_ input: String) -> String {
    input
        .replacingOccurrences(of: "&#34;", with: "\"")
        .replacingOccurrences(of: "“", with: "\"")
        .replacingOccurrences(of: "”", with: "\"")
        .replacingOccurrences(of: "’", with: "'")
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
}

func parseArtistLinks() -> [String: ArtistLinks] {
    let year = DataStore.year
    guard let links = Bundle.main.url(forResource: "\(year)_artist_urls", withExtension: "csv") else {
        return [:]
    }
    let previews = Bundle.main.url(forResource: "\(year)_artist_preview_urls", withExtension: "csv")
    do {
        return try parseArtistLinks(
            contents: String(contentsOf: links, encoding: .utf8),
            previewContents: previews.flatMap { try? String(contentsOf: $0, encoding: .utf8) })
    } catch {
        AppLog.data.error("Cannot read artist links: \(error.localizedDescription)")
        return [:]
    }
}

func parseArtistLinks(
    contents: String,
    previewContents: String? = nil
) -> [String: ArtistLinks] {
    CuratedLinks.shared.parse(
        contents: contents, previewContents: previewContents, normalize: normalizeArtistLinkKey)
}
