import Foundation
import RudolstadtCore

extension ProgramArea: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = Int
    public var id: Int { Int(areaID) }
    var name: LocalizedText { LocalizedText(core: names) }

    convenience init(id: Int, name: LocalizedText) {
        self.init(areaID: Int64(id), names: name.core)
    }
    convenience init(id: Int, germanName: String, englishName: String) {
        self.init(id: id, name: bilingual(germanName, englishName))
    }

    var germanName: String { names["de"] ?? "" }
    var englishName: String { names["en"] ?? "" }
    var localizedName: String { localizedName(locale: .current) }
    func localizedName(locale: Locale) -> String { name.resolved(locale: locale) }

    static let example = Area(id: 3, germanName: "Heinepark (City Park)", englishName: "City Park")
}

extension ProgramPlace: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = FestivalPlaceID
    public var id: ID {
        if placeKey.hasPrefix("n:"), let value = Int(placeKey.dropFirst(2)) {
            return .numeric(value)
        }
        return .text(String(placeKey.dropFirst(2)))
    }
    var stageType: StageType { StageType(rawValue: Int(typeCode)) ?? .unknown }
    var germanName: String { names["de"] ?? "" }
    var englishName: String { names["en"] ?? "" }
    var germanDescription: String? { localizedDescriptions?.text.text(in: LanguageTag("de")) }
    var englishDescription: String? { localizedDescriptions?.text.text(in: LanguageTag("en")) }
    var stageNumber: Int? { stageCode.flatMap(Int.init) }
    var defaultContentLanguage: LanguageTag? { defaultLanguage.map(LanguageTag.init) }
    var localizedNames: LocalizedText? { LocalizedText(core: names) }
    var localizedDescriptions: FestivalContent? { descriptions }
    var admissionCategory: FestivalAdmissionCategory? { admission }
    var mapCategory: MapCategory? { mapGrouping }

    func replacing(
        localizedDescriptions: FestivalContent?? = nil,
        latitude: Double? = nil, longitude: Double? = nil, area: Area?? = nil,
        defaultContentLanguage: LanguageTag?? = nil, locationIsApproximate: Bool? = nil,
        stageCode: String?? = nil, admissionCategory: FestivalAdmissionCategory?? = nil,
        mapCategory: MapCategory?? = nil
    ) -> Stage {
        withMetadata(
            descriptions: localizedDescriptions ?? descriptions,
            latitude: latitude ?? self.latitude, longitude: longitude ?? self.longitude,
            area: area ?? self.area,
            defaultLanguage: defaultContentLanguage.map { $0?.identifier } ?? defaultLanguage,
            locationIsApproximate: locationIsApproximate ?? self.locationIsApproximate,
            stageCode: stageCode ?? self.stageCode,
            admission: admissionCategory ?? admission,
            mapGrouping: mapCategory ?? mapGrouping)
    }

    var name: LocalizedText { localizedNames ?? bilingual(nil, nil) }
    var reference: String? { displayCode }

    var displayCode: String? {
        stageCode
    }

    static func precedes(_ lhs: Stage, _ rhs: Stage) -> Bool {
        switch (lhs.displayCode, rhs.displayCode) {
        case (let left?, let right?) where left != right:
            return left.compare(right, options: .numeric, locale: Locale(identifier: "en_US_POSIX"))
                == .orderedAscending
        case (_?, nil): return true
        case (nil, _?): return false
        default: return lhs.id < rhs.id
        }
    }

    var hasLocation: Bool {
        hasUsableLocation
    }

    static func missing(id: Int) -> Stage {
        Stage(
            id: id, germanName: "Bühne unbekannt", englishName: "Stage unknown",
            germanDescription: nil, englishDescription: nil, stageNumber: nil,
            latitude: .nan, longitude: .nan,
            area: Area(id: 0, germanName: "Bereich unbekannt", englishName: "Area unknown"),
            stageType: .unknown, isMetadataAvailable: false)
    }

    var localizedName: String {
        localizedName(locale: .current)
    }

    func localizedName(locale: Locale) -> String {
        localizedNames?.resolved(locale: locale, defaultLanguage: defaultContentLanguage) ?? ""
    }

    var localizedDescription: String? {
        localizedDescription(locale: .current)
    }

    func localizedDescription(locale: Locale) -> String? {
        if let localizedDescriptions {
            return localizedDescriptions.text.resolved(
                locale: locale, defaultLanguage: defaultContentLanguage)
        }
        return nil
    }

    func matches(searchTerm: String) -> Bool {
        matches(searchTerm: searchTerm, locale: .current)
    }

    func matches(searchTerm: String, locale: Locale) -> Bool {
        let fields = [
            localizedName(locale: locale), area?.localizedName(locale: locale) ?? "",
            localizedDescription(locale: locale) ?? "", displayCode ?? "",
        ].map { normalize(string: $0, locale: locale) }
        return TextSearch.shared.any(fields: fields, search: searchTerm)
    }

    static let example = Stage(
        id: 24,
        germanName: "Große Bühne Heinepark",
        englishName: "Große Bühne Heinepark",
        germanDescription: "Große Bühne Heinepark",
        englishDescription: "Große Bühne Heinepark",
        stageNumber: 6,
        latitude: 50.717028,
        longitude: 11.341074,
        area: .example,
        stageType: .festivalTicket
    )

}

enum StageType: Int, Identifiable, CaseIterable {
    public var id: Int {
        self.rawValue
    }

    case festivalTicket = 1
    case festivalAndDayTicket = 2
    case other = 3
    case unknown = 4

    var germanName: String {
        switch self {
        case .festivalTicket: return "Dauerkarte"
        case .festivalAndDayTicket: return "Dauer- und Tageskarte"
        case .other: return "Sonstige"
        case .unknown: return "Unbekannt"
        }
    }

    var englishName: String {
        switch self {
        case .festivalTicket: return "Festival ticket"
        case .festivalAndDayTicket: return "Day and festival ticket"
        case .other: return "Other"
        case .unknown: return "Unknown"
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

extension Stage {
    convenience init(
        id: FestivalPlaceID, germanName: String, englishName: String,
        germanDescription: String?, englishDescription: String?, stageNumber: Int?,
        latitude: Double, longitude: Double, area: Area?, stageType: StageType,
        isMetadataAvailable: Bool = true, locationIsApproximate: Bool = false,
        stageCode: String? = nil
    ) {
        self.init(
            placeKey: id.coreID, names: bilingual(germanName, englishName).core,
            descriptions: FestivalContent(
                text: bilingual(germanDescription, englishDescription), format: .plainText
            ),
            latitude: latitude, longitude: longitude, area: area,
            typeCode: Int32(stageType.rawValue),
            defaultLanguage: nil, isMetadataAvailable: isMetadataAvailable,
            locationIsApproximate: locationIsApproximate,
            stageCode: stageCode ?? stageNumber.map(String.init),
            admission: nil, mapGrouping: nil)
    }

    convenience init(
        id: Int, germanName: String, englishName: String,
        germanDescription: String?, englishDescription: String?, stageNumber: Int?,
        latitude: Double, longitude: Double, area: Area?, stageType: StageType,
        isMetadataAvailable: Bool = true, locationIsApproximate: Bool = false,
        stageCode: String? = nil
    ) {
        self.init(
            id: .numeric(id), germanName: germanName, englishName: englishName,
            germanDescription: germanDescription, englishDescription: englishDescription,
            stageNumber: stageNumber, latitude: latitude, longitude: longitude,
            area: area, stageType: stageType, isMetadataAvailable: isMetadataAvailable,
            locationIsApproximate: locationIsApproximate, stageCode: stageCode)
    }

    convenience init(id: FestivalPlaceID, name: LocalizedText, reference: String?) {
        self.init(
            placeKey: id.coreID, names: name.core, descriptions: nil,
            latitude: .nan, longitude: .nan, area: nil, typeCode: Int32(StageType.unknown.rawValue),
            defaultLanguage: nil, isMetadataAvailable: true, locationIsApproximate: false,
            stageCode: reference, admission: nil, mapGrouping: nil)
    }
}
