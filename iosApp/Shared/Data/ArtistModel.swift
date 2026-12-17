import Foundation
import RudolstadtCore

// Sendability depends on the Kotlin models staying immutable.
extension ProgramArtist: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = Int
    public var id: Int { Int(artistID) }
    var details: ArtistDetails { content }
    var localizedSummaries: [LanguageTag: ArtistSummary] {
        Dictionary(uniqueKeysWithValues: summaries.map { (LanguageTag($0.language), $0) })
    }
    var groupIDs: [String: Set<String>] { groups.mapValues(Set.init) }
    var defaultContentLanguage: LanguageTag? { defaultLanguage.map(LanguageTag.init) }

    func replacing(
        details: ArtistDetails? = nil, groupIDs: [String: Set<String>]? = nil,
        summaries: [LanguageTag: ArtistSummary]? = nil,
        defaultContentLanguage: LanguageTag?? = nil
    ) -> Artist {
        withMetadata(
            content: details ?? content,
            groups: groupIDs?.mapValues { $0.sorted() } ?? groups,
            summaries: summaries.map { Array($0.values) } ?? self.summaries,
            defaultLanguage: defaultContentLanguage.map { $0?.identifier } ?? defaultLanguage)
    }

    var artistType: ArtistType {
        groups["artist-kind"]?.compactMap(Int.init).first.flatMap(ArtistType.init(rawValue:))
            ?? .other
    }
    var countries: String {
        content.countryDescription.map {
            LocalizedText(core: $0).resolved(defaultLanguage: defaultContentLanguage)
        } ?? ""
    }
    var countryCodes: [String] { content.countryCodes }
    var localizedDescriptions: FestivalContent? { content.descriptions }
    var localizedKeywords: [LanguageTag: [String]] {
        Dictionary(uniqueKeysWithValues: content.keywords.map { (LanguageTag($0.key), $0.value) })
    }
    var musicPreview: FestivalMusicPreview { content.nativePreview }
    var additionalLinks: [FestivalLink] { content.links.compactMap(\.native) }
    convenience init(
        id: Int, name: String, isListed: Bool = true, details: ArtistDetails? = nil,
        groupIDs: [String: Set<String>] = [:], summaries: [LanguageTag: ArtistSummary] = [:]
    ) {
        let details =
            details
            ?? ArtistDetails(
                descriptions: FestivalContent(text: bilingual(nil, nil), format: .plainText),
                thumbnailURL: nil, imageURL: nil, countryCodes: [], links: [])
        self.init(
            artistID: Int64(id), name: name, hiddenFromArtistList: !isListed,
            content: details, groups: groupIDs.mapValues { $0.sorted() },
            summaries: Array(summaries.values), defaultLanguage: nil,
            isMetadataAvailable: !name.isEmpty, fallbackCountryFlags: [])
    }

    private func link(_ id: String) -> URL? { additionalLinks.first { $0.id == id }?.destination }
    var websiteURL: URL? { link("website") }
    var descriptionGerman: String? { localizedDescriptions?.text.text(in: LanguageTag("de")) }
    var descriptionEnglish: String? { localizedDescriptions?.text.text(in: LanguageTag("en")) }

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
        if let localizedDescriptions {
            return formatString(
                localizedDescriptions.text.resolved(
                    locale: locale, defaultLanguage: defaultContentLanguage))
        }
        return nil
    }

    var thumbImageUrl: URL? {
        Self.usableImageURL(from: content.thumbnail ?? "")
    }

    var fullImageUrl: URL? {
        Self.usableImageURL(from: content.image ?? "")
    }

    var videoUrl: URL? { link("youtube") }
    var facebookUrl: URL? { link("facebook") }
    var instagramUrl: URL? { link("instagram") }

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
            descriptions: FestivalContent(text: descriptions, format: .html),
            thumbnail: image, image: image, countryCodes: ["USA"], links: links,
            countryDescription: bilingual("USA", "USA").core, keywords: ["de": tags, "en": tags],
            previewKind: .automatic, previewURL: nil)
        return Artist(
            artistID: 0, name: "Michael Jackson", hiddenFromArtistList: false, content: details,
            groups: ["artist-kind": [String(ArtistType.stage.rawValue)], "genre": ["pop", "rock"]],
            summaries: summaries.values.map { language, text in
                ArtistSummary(text: text, language: language, origin: .aiGenerated, sourceURL: nil)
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
        if !localizedSummaries.isEmpty {
            return LocalizedText(values: localizedSummaries.mapValues(\.text)).resolved(
                locale: locale, defaultLanguage: defaultContentLanguage
            ).nilIfEmpty()
        }
        return nil
    }
}

extension Artist {
    func keywordLabels(locale: Locale = .current) -> [String]? {
        let choices = localizedKeywords.filter { !$0.value.isEmpty }
        let keyText = LocalizedText(
            values: Dictionary(uniqueKeysWithValues: choices.keys.map { ($0, $0.identifier) }))
        if let key = keyText.resolved(locale: locale, defaultLanguage: defaultContentLanguage)
            .nilIfEmpty()
        {
            return choices[LanguageTag(key)]
        }
        return nil
    }
    var flagSymbols: [String] {
        let flags = countryCodes.compactMap(emojiFlag(forRegionCode:))
        return flags.isEmpty ? fallbackCountryFlags : flags
    }
}
