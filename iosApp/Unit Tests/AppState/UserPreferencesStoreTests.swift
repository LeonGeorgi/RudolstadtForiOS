import Foundation
import RudolstadtCore
import Testing
@testable import Rudolstadt

@MainActor
struct FestivalMapStylePreferencesTests {
    @Test(arguments: FestivalMapStyle.allCases)
    func mapStylePersistsAcrossStoreAndFestivalChanges(style: FestivalMapStyle) {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        #expect(settings.mapStyle == .standard)

        settings.mapStyle = style
        settings.festivalEdition = .ludwigsburg2026

        #expect(UserSettings(userDefaults: defaults).mapStyle == style)
        #expect(TestFixtures.userSettings().mapStyle == .standard)
    }

    @Test
    func unknownMapStyleFallsBackWithoutOverwritingTheStoredPreference() {
        let defaults = TestFixtures.isolatedUserDefaults()
        defaults.set("future-style", forKey: "view/map/style/v1")

        #expect(UserSettings(userDefaults: defaults).mapStyle == .standard)
        #expect(defaults.string(forKey: "view/map/style/v1") == "future-style")
    }

    @Test
    func screenshotModeStartsWithTheStandardMap() {
        let settings = TestFixtures.userSettings()
        settings.mapStyle = .satellite

        ScreenshotRuntime.configure(userSettings: settings)

        #expect(settings.mapStyle == .standard)
    }
}

@MainActor
struct UserPreferencesStoreTests {
    @Test
    func scheduleFilterPreservesStoredCodesAndPerEditionKeys() {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        let current = FestivalEdition.current.identity
        let archive = FestivalEdition.archive(2025).identity
        let key = "festival/\(archive.storageKey)/schedule-filter/v1"
        for (code, filter) in [ScheduleFilter.all, .interesting, .optimal, .saved].enumerated() {
            defaults.set(code, forKey: "view/schedule/filtertype")
            #expect(settings.scheduleFilter(for: current) == filter)
            settings.setScheduleFilter(filter, for: archive)
            #expect(defaults.integer(forKey: key) == code)
            #expect(settings.scheduleFilter(for: archive) == filter)
        }
        defaults.set(Int.max, forKey: key)
        #expect(settings.scheduleFilter(for: archive) == .all)
        #expect(settings.scheduleFilter(for: current) == .saved)
    }

    @Test
    func alwaysShowEventDetailsDefaultsOffAndPersistsAcrossFestivalChanges() {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        #expect(!settings.alwaysShowEventDetails)
        settings.alwaysShowEventDetails = true
        settings.festivalEdition = .ludwigsburg2026
        #expect(UserSettings(userDefaults: defaults).alwaysShowEventDetails)
        settings.alwaysShowEventDetails = false
        #expect(!UserSettings(userDefaults: defaults).alwaysShowEventDetails)
    }

    @Test
    func festivalIdentityDistinguishesSameYearAndMigratesExistingYearSelection() {
        let defaults = TestFixtures.isolatedUserDefaults()
        defaults.set(2024, forKey: "festival/selectedYear/v1")
        let settings = UserSettings(userDefaults: defaults)
        #expect(settings.festivalEdition == .archive(2024))
        #expect(FestivalEdition.archive(2026).id != FestivalEdition.ludwigsburg2026.id)
        #expect(FestivalEdition(year: 2026) == .archive(2026))
        #expect(FestivalEdition(year: FestivalConfiguration.year) == .current)
        settings.festivalEdition = .ludwigsburg2026
        #expect(UserSettings(userDefaults: defaults).festivalEdition == .ludwigsburg2026)
        #expect(defaults.integer(forKey: "festival/selectedYear/v1") == 2024)
    }

    @Test
    func removedFestivalSelectionFallsBackWithoutDeletingPersonalData() {
        let defaults = TestFixtures.isolatedUserDefaults()
        defaults.set(2024, forKey: "festival/selectedYear/v1")
        defaults.set("removed-festival-2026", forKey: "festival/selectedEdition/v1")
        defaults.set([42], forKey: "2026/savedEvents")
        let before = defaults.dictionaryRepresentation() as NSDictionary
        #expect(UserSettings(userDefaults: defaults).festivalEdition == .current)
        #expect(before == defaults.dictionaryRepresentation() as NSDictionary)
    }

    @Test(arguments: FestivalEdition.availableEditions)
    func festivalEditionDefaultsToCurrentAndPersistsArchiveSelection(edition: FestivalEdition) {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        #expect(settings.festivalEdition == .current)

        settings.festivalEdition = edition

        #expect(UserSettings(userDefaults: defaults).festivalEdition == edition)
        settings.festivalEdition = .current
        #expect(UserSettings(userDefaults: defaults).festivalEdition == .current)
    }

    @Test
    func unsupportedFestivalEditionFallsBackWithoutChangingExistingPreferences() {
        let defaults = TestFixtures.isolatedUserDefaults()
        defaults.set(2021, forKey: "festival/selectedYear/v1")
        let newsKey = "\(FestivalConfiguration.year)/readNews"
        defaults.set([42], forKey: newsKey)
        let settings = UserSettings(userDefaults: defaults)

        #expect(settings.festivalEdition == .current)
        settings.festivalEdition = FestivalRegistry.rudolstadt(year: 2021, source: FestivalDataProviderStub(), archive: true)
        #expect(settings.festivalEdition == .current)
        settings.festivalEdition = .archive(2024)

        #expect(settings.readNews == [42])
        #expect(defaults.array(forKey: newsKey) as? [Int] == [42])
    }

    @Test
    func screenshotPreferencesStartWithCurrentEdition() {
        let settings = TestFixtures.userSettings()
        settings.festivalEdition = .archive(2024)

        ScreenshotRuntime.configure(userSettings: settings)

        #expect(settings.festivalEdition == .current)
    }

    @Test
    func writesOnlyToInjectedUserDefaults() {
        let key = "view/schedule/viewtype"
        let standardValue = UserDefaults.standard.object(forKey: key) as? Int
        let userDefaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: userDefaults)
        let newValue: ScheduleDisplayMode = standardValue == 1 ? .timeline : .list

        settings.scheduleDisplayMode = newValue

        #expect(userDefaults.integer(forKey: key) == newValue.rawValue)
        #expect(UserDefaults.standard.object(forKey: key) as? Int == standardValue)
    }

    @Test
    func storesUsingDifferentSuitesDoNotShareState() {
        let first = TestFixtures.userSettings()
        let second = TestFixtures.userSettings()

        first.readNews = [42]

        #expect(first.readNews == [42])
        #expect(second.readNews.isEmpty)
    }

    @Test
    func storesUsingTheSameSuiteSharePersistedState() {
        let userDefaults = TestFixtures.isolatedUserDefaults()
        let first = UserSettings(userDefaults: userDefaults)
        let second = UserSettings(userDefaults: userDefaults)

        first.notificationPromptState = .deferred

        #expect(second.notificationPromptState == .deferred)
    }

    @Test
    func persistsArtistGridColumnCount() {
        let userDefaults = TestFixtures.isolatedUserDefaults()
        let first = UserSettings(userDefaults: userDefaults)

        #expect(first.artistGridDensity == .comfortable)

        first.artistGridDensity = .compact

        let second = UserSettings(userDefaults: userDefaults)
        #expect(second.artistGridDensity == .compact)
        #expect(userDefaults.integer(forKey: "view/artist/grid-columns/v1") == 3)
    }

    @Test
    func artistLayoutReadsExistingPreferencesWithoutCopyingState() {
        let userDefaults = TestFixtures.isolatedUserDefaults()
        userDefaults.set(0, forKey: "view/artist/viewtype/v2")
        userDefaults.set(3, forKey: "view/artist/grid-columns/v1")
        let settings = UserSettings(userDefaults: userDefaults)

        #expect(settings.artistPresentationMode == .list)
        #expect(settings.artistGridDensity == .compact)

        userDefaults.set(1, forKey: "view/artist/viewtype/v2")
        userDefaults.set(2, forKey: "view/artist/grid-columns/v1")

        #expect(settings.artistPresentationMode == .grid)
        #expect(settings.artistGridDensity == .comfortable)
    }

    @Test
    func switchingArtistLayoutPreservesGridDensityInInjectedSuite() {
        let userDefaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: userDefaults)
        settings.artistGridDensity = .compact
        settings.artistPresentationMode = .list

        let restoredSettings = UserSettings(userDefaults: userDefaults)
        #expect(restoredSettings.artistPresentationMode == .list)
        #expect(restoredSettings.artistGridDensity == .compact)
        #expect(userDefaults.integer(forKey: "view/artist/viewtype/v2") == 0)
        #expect(userDefaults.integer(forKey: "view/artist/grid-columns/v1") == 3)

        restoredSettings.artistPresentationMode = .grid

        #expect(settings.artistPresentationMode == .grid)
        #expect(settings.artistGridDensity == .compact)
        #expect(TestFixtures.userSettings().artistGridDensity == .comfortable)
    }

    @Test
    func historyChangesFromTheSharedModelSurviveReopeningTheApp() {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        settings.newsHistory.markRead(ids: KotlinCore.ids([8]))
        settings.newsHistory.remember(ids: KotlinCore.ids([8, 9]))
        settings.newsHistory.setInitialized(value: true)

        let reopened = UserSettings(userDefaults: defaults)
        #expect(reopened.readNews == [8])
        #expect(reopened.oldNews == [8, 9])
        #expect(reopened.newsBaselineInitialized)
    }

    @Test
    func marksMultipleNewsItemsAsReadWithoutDuplicates() {
        let settings = TestFixtures.userSettings()
        settings.readNews = [7]

        settings.markNewsAsRead([
            newsItem(id: 7),
            newsItem(id: 8),
            newsItem(id: 8),
        ])

        #expect(settings.readNews == [7, 8])
    }

    private func newsItem(id: Int) -> NewsItem {
        NewsItem(
            id: id,
            languageCode: "en",
            dateAsString: "",
            timeAsString: "",
            shortDescription: "",
            longDescription: "",
            content: ""
        )
    }
}
