import Foundation
import RudolstadtCore

extension PreparedProgram: @unchecked @retroactive Sendable {}
extension ProgramRules: @unchecked @retroactive Sendable {}
extension ProgramDistanceCatalog: @unchecked @retroactive Sendable {}

typealias FestivalEventTagPresentation = ProgramTagPolicy
extension ProgramTagPolicy: @unchecked @retroactive Sendable {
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
    var values = [String: String]()
    if let german, !german.isEmpty { values["de"] = german }
    if let english, !english.isEmpty { values["en"] = english }
    return values
}
