import Foundation
import Testing
@testable import Rudolstadt

struct FestivalDateUtilitiesTests {
    private let calendar = TestFixtures.festivalCalendar

    @Test
    func eventFormattingKeepsMidnightAndLocalizedWeekdayPunctuation() {
        let event = Event(
            id: 1, startDate: TestFixtures.date(dayInJuly: 2, hour: 0, minute: 5, year: 2026),
            knownDate: nil,
            stage: TestFixtures.stage(id: 1), artist: TestFixtures.artist(id: 1))
        #expect(event.timeAsString == "00:05")
        #expect(event.shortWeekDay(locale: Locale(identifier: "de_DE")) == "Do.")
        #expect(event.weekDay(locale: Locale(identifier: "de_DE")) == "Donnerstag")
        #expect(event.shortWeekDay(locale: Locale(identifier: "en_US")) == "Thu")
    }

    @Test
    func archiveWeekdaysAndCurrentDayUseTheExplicitFestivalYear() throws {
        #expect(FestivalDateUtilities.shortWeekDay(
            day: 4, year: 2024, locale: Locale(identifier: "en_US")
        ) == "Thu")
        #expect(FestivalDateUtilities.fullWeekDay(
            day: 7, year: 2024, locale: Locale(identifier: "de_DE")
        ) == "Sonntag")
        let archiveMorning = try #require(FestivalDateUtilities.parse(
            "2024-07-05 04:30", format: "yyyy-MM-dd HH:mm"
        ))
        #expect(FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [4, 5, 6, 7], now: archiveMorning, festivalYear: 2024
        ) == 4)
        #expect(FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [4, 5, 6, 7], now: archiveMorning, festivalYear: 2026
        ) == nil)
    }

    @Test
    func fullWeekDayUsesExplicitLocale() {
        let germanWeekDay = FestivalDateUtilities.fullWeekDay(
            day: 2, year: 2026,
            locale: Locale(identifier: "de_DE")
        )
        let englishWeekDay = FestivalDateUtilities.fullWeekDay(
            day: 2, year: 2026,
            locale: Locale(identifier: "en_US")
        )

        #expect(germanWeekDay == "Donnerstag")
        #expect(englishWeekDay == "Thursday")
    }

    @Test
    func weekDayUsesTheFestivalCalendar() {
        let firstFestivalWeekDay = FestivalDateUtilities.fullWeekDay(
            day: 2, year: 2026,
            locale: Locale(identifier: "de_DE")
        )
        let lastFestivalWeekDay = FestivalDateUtilities.fullWeekDay(
            day: 5, year: 2026,
            locale: Locale(identifier: "de_DE")
        )

        #expect(firstFestivalWeekDay == "Donnerstag")
        #expect(lastFestivalWeekDay == "Sonntag")
    }

    @Test
    func earlyMorningBelongsToPreviousFestivalDay() {
        let now = TestFixtures.date(
            dayInJuly: 4,
            hour: 4,
            minute: 30,
            calendar: calendar
        )

        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [2, 3, 4, 5],
            now: now)

        #expect(festivalDay == 3)
    }

    @Test
    func daytimeBelongsToCalendarFestivalDay() {
        let now = TestFixtures.date(
            dayInJuly: 4,
            hour: 6,
            minute: 0,
            calendar: calendar
        )

        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [2, 3, 4, 5],
            now: now)

        #expect(festivalDay == 4)
    }

    @Test
    func fiveOClockBelongsToCalendarFestivalDay() {
        let now = TestFixtures.date(
            dayInJuly: 4,
            hour: 5,
            minute: 0,
            calendar: calendar
        )

        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [3, 4],
            now: now)

        #expect(festivalDay == 4)
    }

    @Test
    func earlyMorningOnlyRequiresPreviousFestivalDayInProgram() {
        let now = TestFixtures.date(
            dayInJuly: 4,
            hour: 4,
            minute: 30,
            calendar: calendar
        )

        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [3],
            now: now)

        #expect(festivalDay == 3)
    }

    @Test
    func currentFestivalDayUsesBerlinTimeForForeignDeviceCalendar() {
        var tokyoCalendar = Calendar(identifier: .gregorian)
        tokyoCalendar.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .gmt
        let tokyoMorning = TestFixtures.date(dayInJuly: 4, hour: 5, minute: 30, calendar: tokyoCalendar)
        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(eventDays: [3, 4], now: tokyoMorning)

        #expect(festivalDay == 3)
    }

    @Test
    func dateOutsideFestivalReturnsNil() {
        let now = TestFixtures.date(
            dayInJuly: 8,
            hour: 12,
            minute: 0,
            calendar: calendar
        )

        let festivalDay = FestivalDateUtilities.getCurrentFestivalDay(
            eventDays: [2, 3, 4, 5],
            now: now)

        #expect(festivalDay == nil)
    }

    @Test
    func eventTimeCalculationsUseTheStoredZone() {
        let event = TestFixtures.event(
            id: 1,
            dayInJuly: 4,
            timeAsString: "03:30",
            stage: TestFixtures.stage(id: 1),
            artist: TestFixtures.artist(id: 1)
        )

        #expect(event.festivalDay == 3)
        #expect(event.startTimeInMinutes == 27 * 60 + 30)
        let newYork = event.replacing(timeZone: TimeZone(identifier: "America/New_York")!)
        #expect(newYork.festivalDay == 3)
        #expect(newYork.festivalHour == 21)
        #expect(newYork.startTimeInMinutes == 21 * 60 + 30)
    }
}

struct LocalizationDependencyTests {
    @Test
    func artistDescriptionUsesExplicitLocale() {
        let artist = TestFixtures.artist(
            id: 2,
            descriptionGerman: "Deutsche Beschreibung",
            descriptionEnglish: "English description"
        )

        #expect(
            artist.formattedDescription(locale: Locale(identifier: "de_DE"))
                == "Deutsche Beschreibung"
        )
        #expect(
            artist.formattedDescription(locale: Locale(identifier: "en_US"))
                == "English description"
        )
    }
}
