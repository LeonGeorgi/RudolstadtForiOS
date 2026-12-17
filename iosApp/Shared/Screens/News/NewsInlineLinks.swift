//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import RudolstadtCore

func firstWholeMentionAppearanceIndex(in normalizedText: String, candidate: String) -> Int? {
    guard let offset = TextSearch.shared.firstMention(text: normalizedText, candidate: normalizeForNewsMentionMatch(candidate)) else { return nil }
    let index = String.Index(utf16Offset: Int(offset.intValue), in: normalizedText)
    return normalizedText.distance(from: normalizedText.startIndex, to: index)
    }

func normalizeForNewsMentionMatch(_ text: String) -> String {
    TextSearch.shared.normalizedMention(value: normalize(string: text))
    }

func newsInlineMentions(texts: [String], artists: [Artist], stages: [Stage]) -> [ProgramInlineMention] {
    let occupied = texts.map { text in
        detectedLinkRanges(in: text).map { range in
            let native = NSRange(range, in: text)
            return TextMentionRange(start: Int32(native.location), endExclusive: Int32(NSMaxRange(native)))
        }
    }
    return ProgramMentions.shared.inline(
        texts: texts, artists: artists, places: stages, occupiedRanges: occupied,
        fold: { $0.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current) },
        placeName: { $0.localizedName }
    )
}

func inlineStageLinkURL(for stage: Stage) -> URL? {
    var components = URLComponents()
    components.scheme = "rudolstadt"
    components.host = "stage"
    components.path = "/" + stage.placeKey
    return components.url
}

func artistMentionRanges(in text: String, candidate: String) -> [Range<String.Index>] {
    TextMentions.shared.ranges(text: text, candidate: candidate) {
        $0.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
    }.compactMap { match in
        Range(NSRange(location: Int(match.start), length: Int(match.endExclusive - match.start)), in: text)
    }
}

func inlineArtistLinkURL(for artist: Artist) -> URL {
    URL(string: "rudolstadt://artist/\(artist.id)")!
}

private func detectedLinkRanges(in text: String) -> [Range<String.Index>] {
    detectedNewsLinks(in: text).compactMap { Range($0.range, in: text) }
}

func detectedNewsLinks(in text: String) -> [(range: NSRange, url: URL)] {
    var links: [(range: NSRange, url: URL)] = NewsTextLinks.shared.find(text: text).compactMap { link in
        guard let url = URL(string: link.url) else { return nil }
        return (NSRange(location: Int(link.range.start), length: Int(link.range.endExclusive - link.range.start)), url)
    }
    let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue
    )
    let range = NSRange(text.startIndex..<text.endIndex, in: text)

    for match in detector?.matches(in: text, options: [], range: range) ?? [] {
        if let url = match.url, !links.contains(where: { NSIntersectionRange($0.range, match.range).length > 0 }) {
            links.append((match.range, url))
        }
    }
    return links.sorted { $0.range.location < $1.range.location }
}
