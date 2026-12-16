import Foundation
import RudolstadtCore

extension PreparedProgram: @unchecked @retroactive Sendable {}
extension ProgramRules: @unchecked @retroactive Sendable {}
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
    func tags(in events: [Event]) -> [Tag] {
        ProgramPreparation.shared.tags(events: events, policy: self)
    }
}

struct FestivalMapCatalog: Sendable {
    let maps: [FestivalMap]
    let defaultMapID: String
    let categories: [MapCategory]
    let assignments: [FestivalPlaceID: String]
    func category(for placeID: FestivalPlaceID) -> MapCategory? {
        assignments[placeID].flatMap { id in categories.first { $0.id == id } }
    }
}

func bilingual(_ german: String?, _ english: String?) -> LocalizedText {
    var values = [LanguageTag: String]()
    if let german, !german.isEmpty { values[LanguageTag("de")] = german }
    if let english, !english.isEmpty { values[LanguageTag("en")] = english }
    return LocalizedText(values: values)
}
