//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import RudolstadtCore

extension TextMentionRange {
    var nsRange: NSRange { NSRange(location: Int(start), length: Int(endExclusive - start)) }
}

func foldNewsMention(_ value: String) -> String {
    value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
}

func normalizeForNewsMentionMatch(_ text: String) -> String {
    TextSearch.shared.normalizedMention(value: normalize(string: text))
}

func inlineStageLinkURL(for stage: Stage) -> URL? {
    var components = URLComponents()
    components.scheme = "rudolstadt"
    components.host = "stage"
    components.path = "/" + stage.placeKey
    return components.url
}

func inlineArtistLinkURL(for artist: Artist) -> URL { URL(string: "rudolstadt://artist/\(artist.id)")! }

struct NewsTextSection: Equatable {
    struct Link: Equatable {
        let range: NSRange
        let url: URL
        let mention: ProgramInlineMention?
        let previewURL: String?

        init(range: NSRange, url: URL, mention: ProgramInlineMention? = nil) {
            self.range = range
            self.url = url
            self.mention = mention
            previewURL = mention == nil ? NewsLinkPreviews.shared.requestURL(url: url.absoluteString) : nil
        }
    }

    let string: String
    private(set) var links: [Link]

    var previewURLs: Set<String> { Set(links.compactMap(\.previewURL)) }

    func mention(for url: URL) -> ProgramInlineMention? {
        links.first { $0.url == url && $0.mention != nil }?.mention
    }

    init(_ text: String) {
        string = text
        var links = NewsTextLinks.shared.find(text: text)
            .compactMap { link -> Link? in
                guard let url = URL(string: link.url) else { return nil }
                return Link(range: link.range.nsRange, url: url)
            }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in Self.detector?.matches(in: text, range: range) ?? [] {
            if let url = match.url,
                !links.contains(where: { NSIntersectionRange($0.range, match.range).length > 0 })
            {
                links.append(Link(range: match.range, url: url))
            }
        }
        self.links = links
    }

    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func article(subtitle: String = "", body: String, artists: [Artist], stages: [Stage])
        -> (subtitle: Self, body: Self)
    {
        var sections = [Self(subtitle), Self(body)]
        let occupied = sections.map { section in
            section.links.map {
                TextMentionRange(start: Int32($0.range.location), endExclusive: Int32(NSMaxRange($0.range)))
            }
        }
        let mentions = ProgramMentions.shared.inline(
            texts: [subtitle, body], artists: artists, places: stages, occupiedRanges: occupied,
            fold: foldNewsMention,
            placeName: { $0.localizedName })
        for mention in mentions {
            guard
                let url = mention.artist.map(inlineArtistLinkURL) ?? mention.place.flatMap(inlineStageLinkURL)
            else { continue }
            let link = Link(range: mention.range.nsRange, url: url, mention: mention)
            sections[Int(mention.textIndex)].links.append(link)
        }
        return (sections[0], sections[1])
    }
}
