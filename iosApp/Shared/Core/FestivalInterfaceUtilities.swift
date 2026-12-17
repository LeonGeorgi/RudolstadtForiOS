import Foundation
import RudolstadtCore

extension FeatureAvailability {
    var value: Value? {
        if case .available(let value) = self { return value }
        return nil
    }

    var isSupported: Bool {
        if case .unsupported = self { return false }
        return true
    }
}

extension Dictionary where Key == String, Value == String {
    func resolved(locale: Locale = .current, defaultLanguage: String? = nil) -> String {
        let values = Dictionary(
            uniqueKeysWithValues: map { (Locale.canonicalLanguageIdentifier(from: $0.key), $0.value) })
        return LocalizedContent.shared.resolve(
            values: values, requested: locale.identifier,
            defaultLanguage: defaultLanguage.map(Locale.canonicalLanguageIdentifier(from:)))
    }
}

extension FestivalMetadata {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

extension FestivalData {
    func prepared(using metadata: FestivalMetadata) throws -> FestivalData {
        guard identity == nil || identity == metadata.identity else {
            throw FestivalLoadingError.wrongIdentity
        }
        if self.metadata == metadata { return self }
        let program = try ProgramPreparation.shared.bindContext(
            input: coreProgram, days: days, zone: metadata.timeZone.identifier,
            defaultLanguage: metadata.defaultLanguage)
        return FestivalData(
            program: program, artistSimilarities: artistSimilarities,
            walkingDistanceMatrix: walkingDistanceMatrix, days: days, provenance: provenance,
            features: features, metadata: metadata)
    }
}

extension FestivalFeatures {
    func validatingMaps(for stages: [Stage]) -> FestivalFeatures {
        guard let catalog = map.value else { return self }
        let places = Set(stages.map(\.id))
        let ids = Set(catalog.maps.map(\.id))
        if ids.contains(catalog.defaultMapID), ids.count == catalog.maps.count,
            catalog.maps.allSatisfy({ $0.content.isValid(places: places) })
        { return self }
        var result = self
        result.map = .unavailable(.invalidData)
        return result
    }
}

private extension FestivalMapContent {
    func isValid(places: Set<FestivalPlaceID>) -> Bool {
        switch self {
        case .geographic(let coordinates):
            coordinates.allSatisfy { places.contains($0.key) && $0.value.isInBounds }
        case .illustrated(let artwork, let positions):
            [artwork.logicalSize.width, artwork.logicalSize.height].allSatisfy { $0.isFinite && $0 > 0 }
                && positions.allSatisfy { places.contains($0.key) && $0.value.isValid }
        }
    }
}

enum FestivalLoadingError: Error, Equatable {
    case invalidSnapshot
    case unavailable
    case cacheDeletionFailed
    case wrongIdentity
}

extension OccurrenceDay {
    var localDate: DateComponents {
        DateComponents(year: Int(date.year), month: Int(date.month), day: Int(date.day))
    }

    func calendarDate(in calendar: Calendar) -> Date? {
        let components = localDate
        guard let value = calendar.date(from: components), calendar.date(value, matchesComponents: components)
        else { return nil }
        return value
    }

    func scheduleLabel(calendar: Calendar, locale: Locale = .current) -> String {
        guard let value = calendarDate(in: calendar) else { return titles?.resolved(locale: locale) ?? id }
        return formatted(value, template: "EEEdMMM", calendar: calendar, locale: locale)
    }

    func label(calendar: Calendar, locale: Locale = .current) -> String {
        if let titles { return titles.resolved(locale: locale) }
        guard let value = calendarDate(in: calendar) else { return id }
        return formatted(value, template: "EEE", calendar: calendar, locale: locale)
    }

    private func formatted(_ date: Date, template: String, calendar: Calendar, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}
