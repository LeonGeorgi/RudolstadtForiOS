import Foundation
import RudolstadtCore

struct AIArtistData: Sendable {
    let summaryDE: String?
    let summaryEN: String?
    let tagsDE: [String]
    let tagsEN: [String]
    let browseGenreIDs: [String]
    let flags: [String]

}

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
    var thumbImageUrlString: String { thumbImageUrl?.absoluteString ?? "" }
    var fullImageUrlString: String { fullImageUrl?.absoluteString ?? "" }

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

    convenience init(
        id: Int, hiddenFromArtistList: Bool, artistType: ArtistType, name: String,
        countries: String, countryCodes: [String], url: String?, facebookID: String?,
        youtubeID: String?, instagram: String?, descriptionGerman: String?,
        descriptionEnglish: String?,
        thumbImageUrlString: String, fullImageUrlString: String, ai: AIArtistData?,
        isMetadataAvailable: Bool = true
    ) {
        func socialURL(_ value: String?, prefix: String) -> String? {
            guard let value, !value.isEmpty else { return nil }
            return value.contains("http") ? value : prefix + value
        }
        let links = [
            ("website", url),
            ("facebook", socialURL(facebookID, prefix: "https://www.facebook.com/")),
            ("youtube", socialURL(youtubeID, prefix: "https://www.youtube.com/watch?v=")),
            ("instagram", instagram),
        ]
        .compactMap { id, value -> FestivalLink? in
            guard let value, !value.isEmpty, let url = URL(string: value), url.scheme != nil else {
                return nil
            }
            return FestivalLink(
                id: id, title: LocalizedText(values: [LanguageTag("en"): id]),
                destination: url, openingMode: .externalBrowser)
        }
        let details = ArtistDetails(
            descriptions: FestivalContent(
                text: bilingual(descriptionGerman, descriptionEnglish), format: .html),
            thumbnailURL: Self.usableImageURL(from: thumbImageUrlString),
            imageURL: Self.usableImageURL(from: fullImageUrlString),
            countryCodes: countryCodes, links: links,
            countryDescription: bilingual(countries, countries),
            keywords: [LanguageTag("de"): ai?.tagsDE ?? [], LanguageTag("en"): ai?.tagsEN ?? []])
        let summaries = bilingual(ai?.summaryDE, ai?.summaryEN).values.map { language, text in
            ArtistSummary(text: text, language: language, origin: .aiGenerated, sourceURL: nil)
        }
        self.init(
            artistID: Int64(id), name: name, hiddenFromArtistList: hiddenFromArtistList,
            content: details,
            groups: [
                "artist-kind": [String(artistType.rawValue)], "genre": ai?.browseGenreIDs ?? [],
            ],
            summaries: summaries, defaultLanguage: nil, isMetadataAvailable: isMetadataAvailable,
            fallbackCountryFlags: ai?.flags ?? [])
    }

    private func link(_ id: String) -> URL? { additionalLinks.first { $0.id == id }?.destination }
    var url: String? { link("website")?.absoluteString }
    var instagram: String? { link("instagram")?.absoluteString }
    var descriptionGerman: String? { localizedDescriptions?.text.text(in: LanguageTag("de")) }
    var descriptionEnglish: String? { localizedDescriptions?.text.text(in: LanguageTag("en")) }

    func displayName(locale: Locale = .current) -> String {
        isMetadataAvailable
            ? name
            : (locale.appLanguageCodeIdentifier == "de"
                ? "Künstler unbekannt" : "Artist unknown")
    }

    static func missing(id: Int) -> Artist {
        Artist(
            id: id, hiddenFromArtistList: true, artistType: .other, name: "", countries: "",
            countryCodes: [], url: nil, facebookID: nil,
            youtubeID: nil, instagram: nil, descriptionGerman: nil, descriptionEnglish: nil,
            thumbImageUrlString: "", fullImageUrlString: "", ai: nil, isMetadataAvailable: false)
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

    func matches(searchTerm: String) -> Bool {
        matches(searchTerm: searchTerm, locale: .current)
    }

    func matches(searchTerm: String, locale: Locale) -> Bool {
        let fields = [name, formattedDescription(locale: locale) ?? ""].map {
            normalize(string: $0, locale: locale)
        }
        return TextSearch.shared.any(fields: fields, search: searchTerm)
    }

    static let example = Artist(
        id: 0,
        hiddenFromArtistList: false,
        artistType: .stage,
        name: "Michael Jackson",
        countries: "USA",
        countryCodes: ["USA"],
        url: "http://www.michaeljackson.de/",
        facebookID: "michaeljackson",
        youtubeID: "QNJL6nfu__Q",
        instagram: "michaeljackson",
        descriptionGerman:
            "Michael Joseph Jackson (* 29. August 1958 in Gary, Indiana; † 25. Juni 2009 in Los Angeles, Kalifornien) war ein US-amerikanischer Sänger, Tänzer, Songwriter, Autor, Musik- und Filmproduzent sowie Musikmanager. <br> <br> Laut dem Guinness-Buch der Rekorde ist er der erfolgreichste Entertainer aller Zeiten und zugleich der Künstler, der weltweit die meisten Wohltätigkeitsorganisationen finanziell und repräsentativ unterstützte. Für sein Engagement wurde er mehrfach ausgezeichnet und zweimal für den Friedensnobelpreis nominiert. Aufgrund seiner Erfolge in der Musik wird er als „King of Pop“ bezeichnet.",
        descriptionEnglish:
            "Michael Jackson was an American singer, dancer, songwriter, and producer whose recordings and stagecraft reshaped global pop music. His work combined R&B, funk, soul, disco, rock, and theatrical choreography, turning live performance into a precise visual language. Albums like Off the Wall, Thriller, Bad, and Dangerous made him one of the most influential entertainers of the twentieth century.",
        thumbImageUrlString:
            "https://upload.wikimedia.org/wikipedia/commons/3/31/Michael_Jackson1_1988.jpg",
        fullImageUrlString:
            "https://upload.wikimedia.org/wikipedia/commons/3/31/Michael_Jackson1_1988.jpg",
        ai: AIArtistData(
            summaryDE:
                "Michael Jackson war ein US-amerikanischer Sänger, Tänzer und Musikproduzent. Er gilt als einer der erfolgreichsten Entertainer aller Zeiten.",
            summaryEN:
                "Michael Jackson was an American singer, dancer, and music producer. He is considered one of the most successful entertainers of all time.",
            tagsDE: ["Pop", "Rock", "Soul"],
            tagsEN: ["Pop", "Rock", "Soul"],
            browseGenreIDs: ["pop", "rock"],
            flags: ["🇺🇸"]
        )
    )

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

enum ArtistType: Int, Identifiable, CaseIterable {
    public var id: Int {
        self.rawValue
    }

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

    var germanName: String {
        switch self {
        case .stage: return "Bühnenmusik"
        case .dance: return "Tanz"
        case .street: return "Straßenmusik"
        case .other: return "Sonstige"
        }
    }

    var englishName: String {
        switch self {
        case .stage: return "Stage music"
        case .dance: return "Dance"
        case .street: return "Street music"
        case .other: return "Other"
        }
    }

    var localizedName: String {
        localizedName(locale: .current)
    }

    func localizedName(locale: Locale) -> String {
        if locale.appLanguageCodeIdentifier == "de" {
            return germanName
        } else {
            return englishName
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
