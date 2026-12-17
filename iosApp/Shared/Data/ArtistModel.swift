import Foundation
import RudolstadtCore

// Sendability depends on the Kotlin models staying immutable.
extension ProgramArtist: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = Int
    public var id: Int { Int(artistID) }
    var groupIDs: [String: Set<String>] { groups.mapValues(Set.init) }

    var artistType: ArtistType {
        groups["artist-kind"]?.compactMap(Int.init).first.flatMap(ArtistType.init(rawValue:))
            ?? .other
    }
    var countries: String {
        content.countryDescription.map {
            $0.resolved(defaultLanguage: defaultLanguage)
        } ?? ""
    }
    var countryCodes: [String] { content.countryCodes }
    var additionalLinks: [FestivalLink] { content.links.compactMap(\.native) }
    convenience init(
        id: Int, name: String, isListed: Bool = true, details: ArtistDetails? = nil,
        groupIDs: [String: Set<String>] = [:], summaries: [ArtistSummary] = []
    ) {
        let details =
            details
            ?? ArtistDetails(
                descriptions: FestivalContent(texts: bilingual(nil, nil), html: false),
                thumbnailURL: nil, imageURL: nil, countryCodes: [], links: [])
        self.init(
            artistID: Int64(id), name: name, hiddenFromArtistList: !isListed,
            content: details, groups: groupIDs.mapValues { $0.sorted() },
            summaries: summaries, defaultLanguage: nil,
            isMetadataAvailable: !name.isEmpty, fallbackCountryFlags: [])
    }

    func linkURL(_ id: String) -> URL? {
        content.links.lazy.filter { $0.linkID == id }.compactMap { $0.native?.destination }.first
    }

    var descriptionGerman: String? { content.descriptions.texts["de"] }
    var descriptionEnglish: String? { content.descriptions.texts["en"] }

    func displayName(locale: Locale = .current) -> String {
        isMetadataAvailable
            ? name
            : (locale.appLanguageCodeIdentifier == "de"
                ? "Künstler unbekannt" : "Artist unknown")
    }

    static func missing(id: Int) -> Artist {
        Artist(id: id, name: "", isListed: false)
    }

    var formattedName: String {
        formatString(displayName())
    }

    var formattedDescription: String? {
        formattedDescription(locale: .current)
    }

    func formattedDescription(locale: Locale) -> String? {
        formatString(content.descriptions.texts.resolved(locale: locale, defaultLanguage: defaultLanguage))
    }

    var thumbImageUrl: URL? {
        Self.usableImageURL(from: content.thumbnail ?? "")
    }

    var fullImageUrl: URL? {
        Self.usableImageURL(from: content.image ?? "")
    }

    var videoUrl: URL? { linkURL("youtube") }

    static let example: Artist = {
        let image = "https://upload.wikimedia.org/wikipedia/commons/3/31/Michael_Jackson1_1988.jpg"
        let descriptions = bilingual(
            "Michael Joseph Jackson (* 29. August 1958 in Gary, Indiana; † 25. Juni 2009 in Los Angeles, Kalifornien) war ein US-amerikanischer Sänger, Tänzer, Songwriter, Autor, Musik- und Filmproduzent sowie Musikmanager. <br> <br> Laut dem Guinness-Buch der Rekorde ist er der erfolgreichste Entertainer aller Zeiten und zugleich der Künstler, der weltweit die meisten Wohltätigkeitsorganisationen finanziell und repräsentativ unterstützte. Für sein Engagement wurde er mehrfach ausgezeichnet und zweimal für den Friedensnobelpreis nominiert. Aufgrund seiner Erfolge in der Musik wird er als „King of Pop“ bezeichnet.",
            "Michael Jackson was an American singer, dancer, songwriter, and producer whose recordings and stagecraft reshaped global pop music. His work combined R&B, funk, soul, disco, rock, and theatrical choreography, turning live performance into a precise visual language. Albums like Off the Wall, Thriller, Bad, and Dangerous made him one of the most influential entertainers of the twentieth century."
        )
        let summaries = bilingual(
            "Michael Jackson war ein US-amerikanischer Sänger, Tänzer und Musikproduzent. Er gilt als einer der erfolgreichsten Entertainer aller Zeiten.",
            "Michael Jackson was an American singer, dancer, and music producer. He is considered one of the most successful entertainers of all time."
        )
        let links = [
            ("website", "http://www.michaeljackson.de/"),
            ("facebook", "https://www.facebook.com/michaeljackson"),
            ("youtube", "https://www.youtube.com/watch?v=QNJL6nfu__Q"),
        ].map { id, url in
            ProgramLink(linkID: id, titles: ["en": id], destination: url, inAppBrowser: false)
        }
        let tags = ["Pop", "Rock", "Soul"]
        let details = ArtistDetails(
            descriptions: FestivalContent(texts: descriptions, html: true),
            thumbnail: image, image: image, countryCodes: ["USA"], links: links,
            countryDescription: bilingual("USA", "USA"), keywords: ["de": tags, "en": tags],
            previewKind: .automatic, previewURL: nil)
        return Artist(
            artistID: 0, name: "Michael Jackson", hiddenFromArtistList: false, content: details,
            groups: ["artist-kind": [String(ArtistType.stage.rawValue)], "genre": ["pop", "rock"]],
            summaries: summaries.map { language, text in
                ArtistSummary(text: text, language: language, aiGenerated: true, sourceURL: nil)
            },
            defaultLanguage: nil, isMetadataAvailable: true, fallbackCountryFlags: ["🇺🇸"])
    }()

    static func usableImageURL(from urlString: String) -> URL? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed) else {
            return nil
        }

        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !path.isEmpty else {
            return nil
        }

        return url
    }
}

enum ArtistType: Int {
    case stage = 1
    case dance = 2
    case street = 3
    case other = 4

    var okhslHue: Double {
        switch self {
        case .stage: return 0.00
        case .dance: return 0.25
        case .street: return 0.5
        case .other: return 0.75
        }
    }
}

extension Artist {
    func summary(locale: Locale = .current) -> String? {
        guard !summaries.isEmpty else { return nil }
        let texts = Dictionary(uniqueKeysWithValues: summaries.map { ($0.language, $0.text) })
        return texts.resolved(locale: locale, defaultLanguage: defaultLanguage).nilIfEmpty()
    }

    func keywordLabels(locale: Locale = .current) -> [String]? {
        let choices = content.keywords.filter { !$0.value.isEmpty }
        let languages = Dictionary(uniqueKeysWithValues: choices.keys.map { ($0, $0) })
        let key = languages.resolved(locale: locale, defaultLanguage: defaultLanguage)
        return key.isEmpty ? nil : choices[key]
    }

    var flagSymbols: [String] {
        let flags = countryCodes.compactMap(emojiFlag(forRegionCode:))
        return flags.isEmpty ? fallbackCountryFlags : flags
    }
}
