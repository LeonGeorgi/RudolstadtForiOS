import Foundation
import RudolstadtCore

extension ProgramOccurrence: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = Int
    public var id: Int { Int(eventID) }
    var startDate: Date? { startTimestamp.map { Date(timeIntervalSince1970: $0.doubleValue) } }
    var knownDate: Date? { knownDateTimestamp.map { Date(timeIntervalSince1970: $0.doubleValue) } }
    var resolvedDuration: FestivalEventDuration? {
        eventDuration.map {
            FestivalEventDuration(minutes: Int($0.minutes), isEstimated: $0.isEstimated)
        }
    }
    var programDay: FestivalDay? { assignedDay?.native }
    var timeZone: TimeZone { TimeZone(identifier: zoneID) ?? .gmt }
    var durationMinutes: Int? { resolvedDuration?.minutes }

    func replacing(
        stage: Stage? = nil, artist: Artist? = nil, tags: [Tag]? = nil,
        resolvedDuration: FestivalEventDuration?? = nil, programDay: FestivalDay?? = nil,
        timeZone: TimeZone? = nil
    ) -> Event {
        withMetadata(
            stage: stage ?? self.stage, artist: artist ?? self.artist, tags: tags ?? self.tags,
            eventDuration: resolvedDuration.map { $0?.core } ?? eventDuration,
            assignedDay: programDay.map { $0?.core } ?? assignedDay,
            zoneID: timeZone?.identifier ?? zoneID)
    }

    var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = timeZone
        return result
    }

    var artistID: Int { artist.id }
    var placeID: FestivalPlaceID? { stage.isMetadataAvailable ? stage.id : nil }
    var festivalDayID: FestivalDay.ID? { programDay?.id }
    var duration: FestivalEventDuration? { resolvedDuration }
    var tag: Tag? { tags.first }

    convenience init(
        id: Int, startDate: Date?, knownDate: Date?, stage: Stage, artist: Artist,
        tag: Tag? = nil, tags: [Tag]? = nil, durationMinutes: Int? = nil,
        timeZone: TimeZone = FestivalConfiguration.timeZone
    ) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let knownDate = startDate.map { calendar.startOfDay(for: $0) } ?? knownDate
        self.init(
            eventID: Int64(id),
            startTimestamp: startDate.map { KotlinDouble(value: $0.timeIntervalSince1970) },
            knownDateTimestamp: knownDate.map { KotlinDouble(value: $0.timeIntervalSince1970) },
            stage: stage, artist: artist,
            tags: tags ?? tag.map { [$0] } ?? [],
            eventDuration: durationMinutes.map {
                EventDuration(minutes: Int32($0), isEstimated: false)
            },
            assignedDay: nil, zoneID: timeZone.identifier)
    }

    convenience init(
        id: Int, dayInJuly: Int, timeAsString: String, stage: Stage, artist: Artist, tag: Tag?
    ) {
        let day = String(format: "%02d.07.%04d", dayInJuly, FestivalConfiguration.year)
        let knownDate = FestivalDateUtilities.festivalDate(day, format: "dd.MM.yyyy")
        let parts = timeAsString.split(separator: ":").map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        let time: String
        if parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]) {
            time = String(format: "%02d:%02d", hour, minute)
        } else {
            time = ""
        }
        self.init(
            id: id,
            startDate: FestivalDateUtilities.festivalDate(
                day + " " + time, format: "dd.MM.yyyy HH:mm"
            ), knownDate: knownDate, stage: stage, artist: artist, tag: tag)
    }

    var hasCompleteMetadata: Bool { eligibleForPlanning }

    var dayInJuly: Int {
        programDay?.date.day ?? knownDate.map { self.calendar.component(.day, from: $0) } ?? 0
    }

    var timeAsString: String {
        if let startDate {
            return startDate.formatted(
                Date.VerbatimFormatStyle(
                    format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
                    locale: Locale(identifier: "en_US_POSIX"), timeZone: timeZone, calendar: calendar))
        }
        return NSLocalizedString(
            knownDate == nil ? "event.date.unknown" : "event.time.unknown", comment: "")
    }

    var festivalHour: Int { Int(festivalHourValue) }
    var startTimeInMinutes: Int { Int(startMinute) }
    // Zero means that no festival day is known; it must not become a day tab.
    var festivalDay: Int { Int(festivalDayNumber) }
    static func precedes(_ first: Event, _ second: Event) -> Bool {
        ProgramSchedule.shared.precedes(first: first, second: second)
    }

    var secondaryInformation: String {
        secondaryInformation(locale: .current)
    }

    func secondaryInformation(locale: Locale) -> String {
        if let tag = tag {
            return "\(timeAsString) (\(tag.localizedName(locale: locale)))"
        } else {
            return timeAsString
        }
    }

    var shortInformation: String {
        shortInformation(locale: .current)
    }

    func shortInformation(locale: Locale) -> String {
        if let tag = tag {
            let stageName = stage.localizedName(locale: locale)
            let tagName = tag.localizedName(locale: locale)
            return "\(stageName) (\(tagName))"
        } else {
            return stage.localizedName(locale: locale)
        }
    }

    func matches(searchTerm: String) -> Bool {
        matches(
            searchTerm: searchTerm,
            locale: .current
        )
    }

    func matches(
        searchTerm: String,
        locale: Locale
    ) -> Bool {
        let fields = [
            artist.name, stage.localizedName(locale: locale),
            tag?.localizedName(locale: locale) ?? "", timeAsString,
            weekDay(locale: locale),
            shortWeekDay(locale: locale),
        ]
        .map { normalize(string: $0, locale: locale) }
        return TextSearch.shared.all(fields: fields, search: searchTerm)
    }

    var date: Date? { startDate }

    func endDate(durationInMinutes: Int) -> Date? {
        startDate?.addingTimeInterval(Double(max(0, durationInMinutes)) * 60)
    }

    var festivalDate: Date? {
        if let programDay { return programDay.date.date(in: self.calendar) }
        guard let knownDate else { return nil }
        return self.calendar.date(
            byAdding: .day,
            value: startDate != nil && festivalHour >= 24 ? -1 : 0, to: knownDate)
    }

    var weekDay: String { weekDay(locale: .current) }
    func weekDay(locale: Locale) -> String {
        guard let knownDate else { return NSLocalizedString("event.date.unknown", comment: "") }
        return knownDate.formatted(
            Date.VerbatimFormatStyle(
                format: "\(weekday: .wide)", locale: locale, timeZone: timeZone, calendar: self.calendar))
    }

    var shortWeekDay: String { shortWeekDay(locale: .current) }
    func shortWeekDay(locale: Locale) -> String {
        guard let knownDate else { return NSLocalizedString("event.date.unknown", comment: "") }
        return knownDate.formatted(
            Date.VerbatimFormatStyle(
                format: "\(weekday: .abbreviated)", locale: locale, timeZone: timeZone, calendar: self.calendar))
    }

    static let example = Event(
        id: 1,
        dayInJuly: 6,
        timeAsString: "17:00",
        stage: .example,
        artist: .example,
        tag: .example
    )
}

extension ProgramTag: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public typealias ID = String
    public var id: String { tagID }
    var title: LocalizedText { LocalizedText(core: titles) }
    var introduction: LocalizedText? { introductionTexts.map(LocalizedText.init(core:)) }

    convenience init(
        id: String, title: LocalizedText, introduction: LocalizedText? = nil,
        isDiscoverable: Bool = true, showsOnTimeline: Bool = true,
        editorialContent: FestivalEditorialContent? = nil
    ) {
        self.init(
            tagID: id, titles: title.core, introductionTexts: introduction?.core,
            isDiscoverable: isDiscoverable, showsOnTimeline: showsOnTimeline,
            editorialContent: editorialContent)
    }

    convenience init(id: Int, germanName: String, englishName: String) {
        self.init(id: String(id), title: bilingual(germanName, englishName))
    }

    var germanName: String { title.text(in: LanguageTag("de")) ?? "" }
    var englishName: String { title.text(in: LanguageTag("en")) ?? "" }
    var localizedName: String { localizedName(locale: .current) }
    func localizedName(locale: Locale) -> String { title.resolved(locale: locale) }

    static let example = Tag(id: 6, germanName: "Länderschwerpunkt", englishName: "Country Special")
}
