import Foundation
import RudolstadtCore

enum FestivalDateUtilities {
    private static let festivalTimeZone: TimeZone = {
        guard let timeZone = TimeZone(identifier: "Europe/Berlin") else {
            preconditionFailure("Europe/Berlin time zone is unavailable")
        }
        return timeZone
    }()

    static var festivalCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = festivalTimeZone
        return calendar
    }

    static func parse(_ value: String, format: String, timeZone: TimeZone? = nil) -> Date? {
        FestivalTime.shared.parse(value: value, pattern: format, zone: (timeZone ?? festivalTimeZone).identifier)
            .map { Date(timeIntervalSince1970: $0.doubleValue) }
    }

    static func festivalDate(_ value: String, format: String) -> Date? {
        guard let date = parse(value, format: format),
            festivalCalendar.component(.year, from: date) == FestivalConfiguration.year
        else {
            return nil
        }
        return date
    }

    static func format(_ date: Date, pattern: String, locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = festivalCalendar
        formatter.timeZone = festivalTimeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func fullWeekDay(
        day: Int,
        year: Int = FestivalConfiguration.year,
        month: Int = 7,
        locale: Locale = .current
    ) -> String {
        guard day > 0 else { return NSLocalizedString("event.date.unknown", comment: "") }
        let components = DateComponents(year: year, month: month, day: day)
        guard let date = festivalCalendar.date(from: components) else { return "" }
        return format(date, pattern: "EEEE", locale: locale)
    }
}
