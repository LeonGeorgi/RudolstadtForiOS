import Foundation
import RudolstadtCore

extension Locale {
    var appLanguageCodeIdentifier: String? {
        language.languageCode?.identifier
    }
}

func normalize(string: String, locale: Locale = .current) -> String {
    string.folding(
        options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
        locale: locale
    ).trimmingCharacters(in: .whitespacesAndNewlines)
}

func formatString(_ string: String) -> String {
    TextFormatting.shared.formatText(value: string)
}

func detectedURLs(in text: String) -> [URL] {
    let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue
    )
    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return detector?.matches(in: text, options: [], range: range).compactMap(\.url)
        ?? []
}

func detectedURLs(in texts: [String]) -> [URL] {
    var seen = Set<String>()
    return texts.flatMap(detectedURLs).filter { url in
        seen.insert(url.absoluteString).inserted
    }
}

func extractYouTubeVideoID(from url: URL) -> String? {
    MediaLinks.shared.youtube(parts: MediaURLParts(url))
}

func youtubeThumbnailURL(for videoID: String) -> URL? {
    URL(string: MediaLinks.shared.youtubeThumbnail(id: videoID))
}
