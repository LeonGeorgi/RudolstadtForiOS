import Foundation
import RudolstadtCore

extension FestivalCoordinate {
    var isValid: Bool {
        PlaceLocation(id: "", latitude: latitude, longitude: longitude).hasCoordinates
    }
}

enum FestivalPlanCategory: String, Codable, CaseIterable {
    case stage, entrance, food, parking, toilets, firstAid, service, activity

    var localizationKey: String { "site_plan.category.\(rawValue)" }

    var symbolName: String {
        switch self {
        case .stage: "music.mic"
        case .entrance: "door.left.hand.open"
        case .food: "fork.knife"
        case .parking: "parkingsign.circle"
        case .toilets: "figure.stand.dress.line.vertical.figure"
        case .firstAid: "cross.case"
        case .service: "info.circle"
        case .activity: "figure.play"
        }
    }
}

extension PlanLocation {
    func localizedName(locale: Locale = .current) -> String {
        locale.appLanguageCodeIdentifier == "de" ? nameDE : nameEN
    }

    func localizedNote(locale: Locale = .current) -> String? {
        locale.appLanguageCodeIdentifier == "de" ? noteDE : noteEN
    }

    func matches(_ searchTerm: String, locale: Locale = .current) -> Bool {
        let text = [localizedName(locale: locale), localizedNote(locale: locale), reference]
            .compactMap { $0 }.joined(separator: " ")
        return searchTerm.isEmpty || normalize(string: text, locale: locale)
                .contains(normalize(string: searchTerm, locale: locale))
    }
}

/// Bundle these bytes without PNG optimization so the imported checksum stays valid.
extension PlanBackground {
    func resourceURL(bundle: Bundle = .main) -> URL? {
        guard isValid else { return nil }
        return bundle.url(forResource: resourceName, withExtension: "png")
            ?? bundle.url(forResource: resourceName, withExtension: "png", subdirectory: "FestivalBackup")
    }
}

extension SitePlan {
    func resourceURL(bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: resourceName, withExtension: "pdf")
            ?? bundle.url(forResource: resourceName, withExtension: "pdf", subdirectory: "FestivalBackup")
    }

    func location(forStageID id: FestivalPlaceID) -> PlanLocation? {
        locations.first { $0.stageID.map { .numeric($0.intValue) } == id }
    }
}
