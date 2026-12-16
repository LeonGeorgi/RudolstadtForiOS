import Foundation
import RudolstadtCore

extension ProgramArtistCatalog: @unchecked @retroactive Sendable
{
    convenience init(artists: [Int: Artist], groupings: [ArtistGrouping]) {
        self.init(values: Array(artists.values), groupings: groupings)
    }
    func details(for artistID: Int) -> ArtistDetails? { details(id: Int64(artistID)) }
    func availableLanguages(for artistID: Int) -> Set<LanguageTag> {
        Set(languages(id: Int64(artistID)).map(LanguageTag.init))
    }
    func summary(for artistID: Int, language: LanguageTag) -> ArtistSummary? {
        summary(id: Int64(artistID), language: language.identifier)
    }
    func groupIDs(for artistID: Int, in groupingID: String) -> Set<String> {
        groupIDs(id: Int64(artistID), grouping: groupingID)
    }
}
extension ProgramPlaceCatalog: @unchecked @retroactive Sendable
{
    func details(for placeID: FestivalPlaceID) -> FestivalPlaceDetails? {
        details(id: placeID.coreID)
    }
    func areaIDs(for placeID: FestivalPlaceID) -> Set<Int> {
        Set(areaIDs(id: placeID.coreID).map(\.intValue))
    }
    func admission(for placeID: FestivalPlaceID) -> FestivalAdmission? {
        admission(id: placeID.coreID)
    }
    func admission(for eventID: Int) -> FestivalAdmission? { eventAdmission(id: Int64(eventID)) }
}
extension ProgramSimilarityCatalog: @unchecked @retroactive Sendable {
    convenience init(values: [Int: [Int]]) {
        self.init(
            values: values.map {
                SimilarArtistIDs(artistID: Int64($0.key), similarIDs: KotlinCore.ids($0.value))
            })
    }
    func similarArtistIDs(to artistID: Int, limit: Int) -> [Int] {
        similar(id: Int64(artistID), limit: Int32(limit)).map(\.intValue)
    }
}
extension ProgramDistanceCatalog: @unchecked @retroactive Sendable {}

typealias FestivalEventTagPresentation = ProgramTagPolicy
extension ProgramTagPolicy: @unchecked @retroactive Sendable {
    convenience init(
        discoveryOrder: [String]? = nil, hiddenTimelineNames: Set<String> = [],
        titleOverrides: [String: LocalizedText] = [:], introductions: [String: LocalizedText] = [:]
    ) {
        self.init(
            discoveryOrder: discoveryOrder, hiddenTimelineNames: hiddenTimelineNames,
            titleOverrides: titleOverrides.mapValues(\.core),
            introductions: introductions.mapValues(\.core))
    }
    var core: ProgramTagPolicy { self }
    func tags(in events: [Event]) -> [Tag] {
        ProgramPreparation.shared.tags(events: events, policy: self)
    }
}

struct FestivalMapCatalog: FestivalMapProviding {
    let maps: [FestivalMap]
    let defaultMapID: String
    let categories: [MapCategory]
    let assignments: [FestivalPlaceID: String]
    func category(for placeID: FestivalPlaceID) -> MapCategory? {
        assignments[placeID].flatMap { id in categories.first { $0.id == id } }
    }
}

struct FestivalPlanCatalog: FestivalSitePlanProviding {
    let document: SitePlanDocument
    let positions: [FestivalPlaceID: SitePlanPosition]
    func position(for placeID: FestivalPlaceID) -> SitePlanPosition? { positions[placeID] }
}

struct FestivalInformationCatalog: FestivalInformationProviding {
    let pages: [FestivalInformationPage]
    func page(for id: String) -> FestivalInformationPage? { pages.first { $0.id == id } }
}

func bilingual(_ german: String?, _ english: String?) -> LocalizedText {
    var values = [LanguageTag: String]()
    if let german, !german.isEmpty { values[LanguageTag("de")] = german }
    if let english, !english.isEmpty { values[LanguageTag("en")] = english }
    return LocalizedText(values: values)
}
