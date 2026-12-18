import Foundation
import Testing
import class RudolstadtCore.DurationResolver
import class RudolstadtCore.EventDetailContent
import class RudolstadtCore.EventDetailsFeature
import class RudolstadtCore.EventDuration
import class RudolstadtCore.FestivalDays
import class RudolstadtCore.ProgramContent
import class RudolstadtCore.ProgramLink
import class RudolstadtCore.ProgramDay
import class RudolstadtCore.ProgramRules
import class RudolstadtCore.ProgramEditorialContent
@testable import Rudolstadt

@MainActor
struct FestivalAdapterContractTests {
    @Test
    func nativeCatalogUsesSharedEditionOrderAndBackupPriority() {
        let definitions = FestivalMetadata.companion
        let registered = FestivalRegistry.catalog.editions.prefix(definitions.all.count)
        #expect(registered.map(\.identity) == definitions.all.map(\.identity))
        #expect(FestivalEdition.current.identity == definitions.current.identity)
        let backups = registered.filter { $0.isArchive }.map { $0.metadata.bundledProgramURL?.lastPathComponent }
        #expect(backups == [
            "2026_rudolstadt_data.json", "2025_archive.json", "2024_archive.json",
            "2023_archive.json", "2022_archive.json", "2019_archive.json"
        ])
    }

    @Test
    func archiveIgnoresLiveCacheAndRefreshEvenWithARefreshableProvider() async throws {
        let raw = TestFixtures.festivalData(events: [])
        let adapter = FestivalRegistry.rudolstadt(
            year: raw.festivalYear,
            source: FestivalDataProviderStub(cachedData: .loaded(raw), bundledData: .loaded(raw),
                refreshResult: .success(raw)),
            archive: true)
        let store = DataStore(userSettings: TestFixtures.userSettings(), edition: adapter, loadInitialData: false)
        await store.loadOrRefreshFestivalData()
        #expect(!store.edition.canRefresh)
        #expect(store.festivalDataProvenance?.source == .bundledArchive)
        #expect(store.edition.isArchive)
    }

    @Test
    func publishedArchiveKeepsChronologicalDiscoveryAndHistoricalPlaces() async throws {
        let store = DataStore(userSettings: TestFixtures.userSettings(), edition: .archive(2025), loadInitialData: false)
        await store.loadOrRefreshFestivalData()
        let data = try #require(store.loadedFestivalData)
        #expect(data.identity == FestivalEdition.archive(2025).identity)
        #expect(data.provenance?.source == .bundledArchive)
        #expect(data.stages.count == 35)
        #expect(data.walkingDistanceMatrix == .empty)
        #expect(data.features.planning == nil)
        let ids = data.tags.filter(\.isDiscoverable).map(\.id)
        #expect(ids == ["7", "15", "22", "10", "16", "20", "8", "17", "4"])
        let event = try #require(data.events.first)
        #expect(data.artists.first { $0.id == event.artist.id } === event.artist)
        #expect(data.stages.first { $0.id == event.stage.id } === event.stage)
    }

    @Test
    func ludwigsburgOffersBothMapsWithoutAreasOrAutomaticPlanning() async throws {
        let adapter = try #require(FestivalRegistry.catalog.edition(for: FestivalEdition.ludwigsburg2026.identity))
        let snapshot = try #require(try await adapter.loadBundledProgram())
        #expect(snapshot.artists.count == 37)
        #expect(snapshot.events.count == 219)
        let opening = try #require(snapshot.events.first { $0.artist.id == 1 && $0.timeAsString == "14:20" })
        let start = try #require(opening.startDate)
        let day = FestivalDays.shared.current(days: snapshot.days.map(\.date), now: start.timeIntervalSince1970)
        #expect(day?.month == 6)
        #expect(day?.day == 20)
        #expect(snapshot.stages.count == 49)
        #expect(snapshot.areas.isEmpty)
        #expect(snapshot.features.planning == nil)
        let maps = try #require(snapshot.features.map.value)
        #expect(maps.maps.map(\.id) == ["geographic", "site-plan"])
        let illustratedMap = try #require(maps.maps.first { $0.id == "site-plan" })
        guard case .illustrated(let artwork, let positions) = illustratedMap.content else {
            Issue.record("Expected the illustrated map")
            return
        }
        if case .rasterImage = artwork.format { } else { Issue.record("Expected an unlabelled background image") }
        #expect(artwork.localFileURL.pathExtension == "png")
        #expect(positions.count == 44)
        #expect(positions[.numeric(9)] != nil)
        #expect(snapshot.features.sitePlan.value?.localFileURL.pathExtension == "pdf")
        #expect(snapshot.stages.first { $0.id == .numeric(9) }?.reference == "A")
        let stage = try #require(snapshot.stages.first { $0.id == .numeric(9) })
        let stageDescription = try #require(stage.descriptions?.texts)
        #expect(stageDescription["de"]?.contains("Stimmkarten") == true)
        #expect(stageDescription["en"]?.contains("Voting-card") == true)
        #expect(snapshot.events.allSatisfy { $0.eventDuration?.isEstimated == false })
    }

    @Test
    func geographicMapIncludesUnnumberedPlacesAndParkingWithoutInventingMissingCoordinates() throws {
        let located = TestFixtures.stage(id: 101)
        let unlocated = TestFixtures.stage(id: 102, latitude: 0, longitude: 0)
        let raw = TestFixtures.festivalData(events: [
            TestFixtures.event(id: 1, dayInJuly: 3, timeAsString: "12:00", stage: located, artist: TestFixtures.artist(id: 1)),
            TestFixtures.event(id: 2, dayInJuly: 3, timeAsString: "13:00", stage: unlocated, artist: TestFixtures.artist(id: 2))
        ])
        let adapter = FestivalRegistry.rudolstadt(year: FestivalConfiguration.year, source: FestivalDataProviderStub(), archive: false)
        let snapshot = try adapter.prepare(raw, source: .preview)
        let maps = try #require(snapshot.features.map.value)
        let coordinates = try #require(maps.maps.compactMap { map -> [FestivalPlaceID: FestivalCoordinate]? in
                if case .geographic(let coordinates) = map.content { return coordinates }
                return nil
            }.first)
        #expect(located.displayCode == nil)
        #expect(Set(coordinates.keys) == [.numeric(101), .text("parking-raiffeisen"), .text("parking-correns")])
        #expect(snapshot.stages.contains { $0.id == .numeric(102) })
        for id in [FestivalPlaceID.text("parking-raiffeisen"), .text("parking-correns")] {
            #expect(maps.category(for: id)?.id == "parking")
            #expect(maps.category(for: id)?.systemImageName == "parkingsign.circle")
        }
    }

    @Test
    func disablingPlanningPreservesPublishedTimelineDurations() async throws {
        let settings = UserSettings(userDefaults: TestFixtures.isolatedUserDefaults())
        let store = DataStore(userSettings: settings, edition: .ludwigsburg2026, loadInitialData: false)
        await store.loadOrRefreshFestivalData()
        let before = try #require(store.loadedFestivalData).events.compactMap(\.eventDuration)
        await store.refreshRecommendations()
        let after = try #require(store.loadedFestivalData).events.compactMap(\.eventDuration)
        #expect(before == after)
        #expect(before.count == 219)
        if case .success(let data) = store.festivalData {
            #expect(data.events.compactMap(\.durationMinutes).count == 219)
            #expect(data.stages.allSatisfy { $0.area == nil })
        } else { Issue.record("Expected a usable timeline without an optimizer") }
    }

    @Test
    func programSupportsTextPlaceIDsAndIndependentCalendarDays() throws {
        let fixture = try fixture()
        let snapshot = try fixture.snapshot.prepared(using: fixture.metadata)
        let data = snapshot
        #expect(data.events.first?.stage.id == .text("courtyard"))
        #expect(data.events.first?.assignedDay?.localDate == DateComponents(year: 2027, month: 1, day: 1))
        #expect(data.events.first?.knownDate == fixture.snapshot.events.first?.knownDate)
        #expect(data.stages.first?.area == nil)
        #expect(!snapshot.features.map.isSupported)
        #expect(snapshot.features.planning == nil)
    }

    @Test
    func invalidOptionalMapDoesNotMakeProgramUnavailable() throws {
        let fixture = try fixture()
        let map = FestivalMap(id: "broken", title: text("Plan"), content: .geographic(coordinates: [
            .text("courtyard"): FestivalCoordinate(latitude: 200, longitude: 9, isApproximate: false, sourceURL: nil)
            ]))
        let provider = FestivalMapCatalog(maps: [map], defaultMapID: map.id, categories: [], assignments: [:])
        let input = fixture.snapshot.replacing(features: FestivalFeatures(map: .available(provider)))
        let output = try input.prepared(using: fixture.metadata)
        #expect(output.events.count == 1)
        if case .unavailable = output.features.map { } else { Issue.record("Expected an explicit map failure") }
    }

    @Test
    func catalogRejectsDuplicateRegistrationAndUnknownDefault() throws {
        let value = try fixture()
        let adapter = FestivalEdition(metadata: value.metadata, source: ContractSource(snapshot: value.snapshot), informationPages: [])
        #expect(throws: (any Error).self) {
            try FestivalCatalog(editions: [adapter, adapter], defaultIdentity: adapter.metadata.identity)
        }
        #expect(throws: (any Error).self) {
            try FestivalCatalog(editions: [adapter], defaultIdentity: FestivalIdentity(festivalID: "other", editionID: "2027"))
        }
    }

    @Test
    func suppliedDurationWinsAndEstimatesDoNotRequirePlanning() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let stage = Stage(id: .text("stage"), name: text("Stage"), reference: nil)
        let artist = TestFixtures.artist(id: 1)
        let events = [
            Event(id: 1, startDate: start, knownDate: start, stage: stage, artist: artist, durationMinutes: 25),
            Event(id: 136107827955517, startDate: start.addingTimeInterval(3600), knownDate: start, stage: stage, artist: artist),
            Event(id: 3, startDate: nil, knownDate: nil, stage: .missing(id: -3), artist: artist)
        ]
        let resolved = DurationResolver.shared.withDurations(events: events)
        #expect(resolved[0].eventDuration == EventDuration(minutes: 25, isEstimated: false))
        #expect(resolved[1].id == 136107827955517)
        #expect(resolved[1].eventDuration?.isEstimated == true)
        #expect(resolved[2].eventDuration == nil)
    }

    @Test
    func rejectedIdentityDoesNotReplaceConfirmedProgram() throws {
        let fixture = try fixture()
        let adapter = FestivalEdition(metadata: fixture.metadata, source: ContractSource(snapshot: fixture.snapshot), informationPages: [])
        let store = DataStore(userSettings: UserSettings(userDefaults: TestFixtures.isolatedUserDefaults()),
            edition: adapter, loadInitialData: false)
        try store.install(fixture.snapshot)
        let other = fixture.snapshot.replacing(identity: FestivalIdentity(festivalID: "other", editionID: "2027"))
        #expect(throws: (any Error).self) { try store.install(other) }
        #expect(store.loadedFestivalData?.identity == fixture.metadata.identity)
        #expect(store.festivalProfileStore.userDataPolicy.artistNotes == .readOnly)
    }

    @Test
    func readOnlyNotesPreserveExistingValuesWhileRatingsAndSavedEventsRemainEditable() async throws {
        let fixture = try fixture()
        let defaults = TestFixtures.isolatedUserDefaults()
        let persistence = UserDefaultsFestivalProfilePersistence(userDefaults: defaults,
            festivalYear: 0, namespace: fixture.metadata.identity.storageKey)
        let original = FestivalProfileStore(cloudSyncEnabled: false, persistence: persistence)
        let artist = TestFixtures.artist(id: 1)
        original.setArtistNote(for: artist, note: "Existing note")
        await original.flushPendingPersistence()
        let store = DataStore(userSettings: UserSettings(userDefaults: defaults),
            edition: FestivalEdition(metadata: fixture.metadata, source: ContractSource(snapshot: fixture.snapshot), informationPages: []), loadInitialData: false)
        try store.install(fixture.snapshot)
        let profile = store.festivalProfileStore
        profile.setArtistNote(forArtistID: 1, note: "Replacement")
        profile.setArtistRating(for: artist, rating: 3)
        if case .success(let data) = store.festivalData, let event = data.events.first {
            profile.toggleSavedEvent(event)
        }
        #expect(profile.artistNotes["1"] == "Existing note")
        #expect(profile.rating(for: 1) == 3)
        #expect(profile.savedEvents == [1])
        await profile.flushPendingPersistence()
        let restored = FestivalProfileStore(cloudSyncEnabled: false, persistence: persistence)
        #expect(restored.artistNotes["1"] == "Existing note")
        #expect(restored.savedEvents == [1])
    }

    @Test
    func oldLudwigsburgNamespaceRetainsRatingsNotesAndSavedEvents() async {
        let defaults = TestFixtures.isolatedUserDefaults()
        let identity = FestivalEdition.ludwigsburg2026.identity
        let old = FestivalProfileStore(cloudSyncEnabled: false,
            persistence: UserDefaultsFestivalProfilePersistence(userDefaults: defaults,
                festivalYear: 2026, namespace: "ludwigsburg-2026"))
        let artist = TestFixtures.artist(id: 1)
        old.setArtistRating(for: artist, rating: 2)
        old.setArtistNote(for: artist, note: "Old local note")
        old.toggleSavedEvent(TestFixtures.event(id: 99, dayInJuly: 3, timeAsString: "12:00",
                stage: TestFixtures.stage(id: 1), artist: artist))
        await old.flushPendingPersistence()
        let store = DataStore(userSettings: UserSettings(userDefaults: defaults),
            edition: .ludwigsburg2026, loadInitialData: false)
        #expect(store.metadata.identity == identity)
        #expect(store.festivalProfileStore.rating(for: 1) == 2)
        #expect(store.festivalProfileStore.artistNotes["1"] == "Old local note")
        #expect(store.festivalProfileStore.savedEvents == [99])
        store.festivalProfileStore.setArtistNote(forArtistID: 1, note: "Updated")
        await store.festivalProfileStore.flushPendingPersistence()
        let restored = DataStore(userSettings: UserSettings(userDefaults: defaults),
            edition: .ludwigsburg2026, loadInitialData: false)
        #expect(restored.festivalProfileStore.artistNotes["1"] == "Updated")
    }

    @Test
    func invalidDatesDoNotRollOverAndDayTitlesStillUseTheRequestedLanguage() {
        let invalid = FestivalDay(date: ProgramDay(
            id: "extra", year: 2027, month: 2, day: 29, start: 0, end: 86400),
            titles: ["de": "Zusatztag", "en": "Extra day"])
        let calendar = Calendar(identifier: .gregorian)
        #expect(invalid.calendarDate(in: calendar) == nil)
        #expect(invalid.scheduleLabel(calendar: calendar, locale: Locale(identifier: "en_GB")) == "Extra day")
    }

    @Test
    func localizedContentSupportsArbitraryLanguagesAndRegionalFallback() {
        let content: LocalizedText = ["fr": "Bonjour", "ja": "こんにちは"]
        #expect(content.resolved(locale: Locale(identifier: "fr_CA")) == "Bonjour")
        #expect(content.resolved(locale: Locale(identifier: "ja_JP")) == "こんにちは")
        #expect(content.resolved(locale: Locale(identifier: "es"), defaultLanguage: "ja") == "こんにちは")
    }

    @Test
    func programLinksRequireASchemeAndPreserveTheBrowserChoice() throws {
        let invalid = ProgramLink(linkID: "local", titles: [:], destination: "/plan", inAppBrowser: false)
        #expect(invalid.detailLink == nil)
        for embedded in [true, false] {
            let link = ProgramLink(
                linkID: "info", titles: text("Info"), destination: "https://example.com/plan",
                inAppBrowser: embedded)
            let detail = try #require(link.detailLink)
            #expect(detail.id == "info")
            #expect(detail.title == "Info")
            #expect(detail.destination.absoluteString == link.destination)
            #expect(detail.inAppBrowser == embedded)
        }
    }

    @Test
    func preparingProgramRetainsLocalizedContentTagsAndLinkedArtist() throws {
        let fixture = try fixture()
        let url = try #require(URL(string: "https://example.com/artist"))
        let link = ProgramLink(linkID: "music", titles: text("Musique"), destination: url.absoluteString, inAppBrowser: false)
        let summary = ArtistSummary(text: "Résumé", language: "fr", aiGenerated: false, sourceURL: url.absoluteString)
        let artist = Artist(id: 1, name: "Artist", details: ArtistDetails(
                descriptions: FestivalContent(texts: text("Description"), html: false),
            thumbnailURL: url, imageURL: url, countryCodes: ["FR"], links: [link],
            countryDescription: text("France"), keywords: ["fr": ["folk"]], previewKind: .disabled),
            groupIDs: ["custom": ["folk"]], summaries: [summary])
        let tag = Tag(id: "opening-workshop", title: text("Atelier"), showsOnTimeline: false)
        let data = fixture.snapshot.replacing(
            artists: [artist], events: [fixture.snapshot.events[0].replacing(tags: [tag])])

        let prepared = try data.prepared(using: fixture.metadata)
        let again = try prepared.prepared(using: fixture.metadata)
        #expect(again.coreProgram === prepared.coreProgram)
        let event = try #require(again.events.first)

        #expect(event.artist.formattedDescription(locale: Locale(identifier: "fr")) == "Description")
        #expect(event.artist.content.links.compactMap(\.detailLink).map(\.destination) == [url])
        #expect(event.artist.summary(locale: Locale(identifier: "fr")) == "Résumé")
        #expect(event.artist.keywordLabels(locale: Locale(identifier: "fr")) == ["folk"])
        #expect(event.artist.groups == ["custom": ["folk"]])
        #expect(event.artist.thumbImageUrl == url)
        #expect(event.tags.map(\.id) == ["opening-workshop"])
        #expect(event.tag?.showsOnTimeline == false)
        #expect(event.assignedDay?.localDate == DateComponents(year: 2027, month: 1, day: 1))
        #expect(again.festivalYear == 2027)
        #expect(again.provenance == data.provenance)
    }

    @Test
    func sourcePreparationPreservesIncompleteEventsAndEstimatedDurations() throws {
        let artist = TestFixtures.artist(id: 10)
        let stage = TestFixtures.stage(id: 20)
        var estimated = TestFixtures.event(id: 30, dayInJuly: 3, timeAsString: "15:00", stage: stage, artist: artist)
        estimated = estimated.replacing(resolvedDuration: EventDuration(minutes: 40, isEstimated: true))
        estimated = estimated.replacing(tags: [Tag(id: "workshop", title: text("Atelier"))])
        let unknown = Event(id: 31, startDate: nil, knownDate: nil,
            stage: .missing(id: -31), artist: .missing(id: -31))
        let raw = TestFixtures.festivalData(events: [estimated, unknown])
        let adapter = FestivalRegistry.rudolstadt(year: FestivalConfiguration.year, source: FestivalDataProviderStub(),
            archive: false, includesSupplementaryInformation: false)

        let data = try adapter.prepare(raw, source: .staleCache)

        #expect(data.events.map(\.id) == [30, 31])
        #expect(data.events[0].eventDuration == EventDuration(minutes: 40, isEstimated: true))
        #expect(data.events[0].tag?.title["fr"] == "Atelier")
        #expect(data.events[1].startDate == nil)
        #expect(data.events[1].knownDate == nil)
        #expect(!data.events[1].artist.isMetadataAvailable)
        #expect(!data.events[1].stage.isMetadataAvailable)
        #expect(data.provenance?.source == .staleCache)
    }

    @Test
    func sourcePreparationRejectsAnotherFestivalEvenInTheSameYear() throws {
        let data = TestFixtures.festivalData(events: []).replacing(identity: FestivalEdition.ludwigsburg2026.identity)
        let adapter = FestivalRegistry.rudolstadt(year: FestivalConfiguration.year, source: FestivalDataProviderStub(), archive: false)
        #expect(throws: FestivalLoadingError.wrongIdentity) { try adapter.prepare(data, source: .cache) }
    }

    @Test
    func installingProgramPublishesDataAndProvenanceTogether() throws {
        let fixture = try fixture()
        let store = DataStore(userSettings: TestFixtures.userSettings(),
            edition: FestivalEdition(metadata: fixture.metadata, source: ContractSource(snapshot: fixture.snapshot), informationPages: []), loadInitialData: false)
        var publishedSources = [FestivalDataSource]()
        store.onWatchSnapshotInputsChange = { [weak store] in
            if let source = store?.loadedFestivalData?.provenance?.source { publishedSources.append(source) }
        }

        try store.install(fixture.snapshot)

        #expect(publishedSources == [.preview])
        #expect(store.festivalDataProvenance == store.loadedFestivalData?.provenance)
    }

    @Test
    func deletingCachePreservesTheVisibleProgramsProvenance() async throws {
        let fixture = try fixture()
        var data = fixture.snapshot
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        data.provenance = FestivalDataProvenance(source: .cache, dataUpdatedAt: date, refreshCheckedAt: date)
        let store = DataStore(userSettings: TestFixtures.userSettings(),
            edition: FestivalEdition(metadata: fixture.metadata, source: ContractSource(snapshot: data), informationPages: []), loadInitialData: false)
        try store.install(data)
        #expect(store.festivalDataLastDownloadDate == date)

        #expect(await store.deleteCachedFestivalData())

        #expect(store.festivalDataLastDownloadDate == nil)
        #expect(store.festivalDataProvenance == data.provenance)
        #expect(store.loadedFestivalData?.events.map(\.id) == data.events.map(\.id))
    }

    @Test
    func concertDetailsAreOptInAndDoNotControlTagDiscovery() throws {
        let fixture = try fixture()
        let original = try #require(fixture.snapshot.events.first)
        let tag = Tag(id: "workshop", title: text("Atelier"))
        let input = fixture.snapshot.replacing(events: [original.replacing(tags: [tag])])
        let output = try input.prepared(using: fixture.metadata)
        #expect(!output.features.eventDetails.isSupported)
        #expect(output.tags.map(\.id) == ["workshop"])
        #expect(output.eventDestination(output.events[0]) == .artist(
            id: original.artist.id, highlightedEventId: original.id))
        #expect(output.eventDestination(output.events[0], fallback: .stage(
            id: original.stage.id, highlightedEventId: original.id)) == .stage(
                id: original.stage.id, highlightedEventId: original.id))
    }

    @Test
    func enabledButEmptyDetailsUseConcertNavigationAndSurviveCoreRoundTrips() throws {
        let fixture = try fixture()
        let input = fixture.snapshot.replacing(features: FestivalFeatures(eventDetails: .available(EventDetailsFeature(contents: []))))
        let output = try input.prepared(using: fixture.metadata)
        let event = try #require(output.events.first)
        #expect(output.features.eventDetails.isSupported)
        #expect(output.features.eventDetails.value?.details(id: event.eventID) == nil)
        #expect(output.eventDestination(event) == .festival(.event(event.id)))
        #expect(output.eventDestination(event, fallback: .stage(id: event.stage.id,
            highlightedEventId: event.id)) == .festival(.event(event.id)))
        let restored = try KotlinCore.bridge.decodeProgram(
            cacheJSON: KotlinCore.bridge.encodeProgram(program: output.coreProgram))
        #expect(restored.eventDetails != nil)
        #expect(try restored.sourceInput(curated: false).eventDetails.isSupported)
    }

    @Test
    func personalDetailPreferenceChangesNavigationWithoutEnablingFestivalContent() throws {
        let fixture = try fixture()
        let event = try #require(fixture.snapshot.events.first)
        let fallback = AppNavigationRoute.stage(id: event.stage.id, highlightedEventId: event.id)
        #expect(!fixture.snapshot.features.eventDetails.isSupported)
        #expect(fixture.snapshot.eventDestination(event, fallback: fallback) == fallback)
        #expect(fixture.snapshot.eventDestination(
            event, fallback: fallback, alwaysShowDetails: true) == .festival(.event(event.id)))
        #expect(!fixture.snapshot.features.eventDetails.isSupported)
        #expect(fixture.snapshot.features.eventDetails.value == nil)
    }

    @Test
    func concertDetailsRemainCanonicalThroughPreparation() throws {
        let fixture = try fixture()
        let event = try #require(fixture.snapshot.events.first)
        let content = ProgramEditorialContent(
            article: ProgramContent(texts: ["fr": "Informations du concert"], html: false),
            fields: [], links: [])
        let input = fixture.snapshot.replacing(features: FestivalFeatures(eventDetails: .available(EventDetailsFeature(contents: [
            EventDetailContent(eventID: event.eventID, content: content)
        ]))))
        let output = try input.prepared(using: fixture.metadata)
        #expect(output.coreProgram.eventDetails?.details(id: event.eventID) === content)
        #expect(output.features.eventDetails.value?.details(id: event.eventID) === content)
    }

    @Test
    func unavailableConcertDetailsStaySupportedWithoutContents() throws {
        let fixture = try fixture()
        let input = fixture.snapshot.replacing(features: FestivalFeatures(eventDetails: .unavailable(.missingData)))
        let output = try input.prepared(using: fixture.metadata)
        #expect(output.features.eventDetails.isSupported)
        #expect(output.features.eventDetails.value == nil)
        #expect(output.eventDestination(output.events[0]) == .festival(.event(output.events[0].id)))
    }

    @Test
    func sourceAdapterDoesNotEnableDetailsForOrdinaryProgramTags() throws {
        let raw = TestFixtures.festivalData(events: [TestFixtures.event(id: 1, dayInJuly: 3,
            timeAsString: "12:00", stage: TestFixtures.stage(id: 1), artist: TestFixtures.artist(id: 1))])
        let adapter = FestivalRegistry.rudolstadt(year: FestivalConfiguration.year, source: FestivalDataProviderStub(), archive: false)
        let disabled = try adapter.prepare(raw, source: .preview)
        #expect(!disabled.features.eventDetails.isSupported)
        let enabled = raw.replacing(features: FestivalFeatures(eventDetails: .available(EventDetailsFeature(contents: []))))
        #expect(try adapter.prepare(enabled, source: .preview).features.eventDetails.isSupported)
        let unavailable = raw.replacing(features: FestivalFeatures(eventDetails: .unavailable(.missingData)))
        let output = try adapter.prepare(unavailable, source: .preview)
        #expect(output.features.eventDetails.isSupported)
        #expect(output.features.eventDetails.value == nil)
    }

    private func fixture() throws -> (metadata: FestivalMetadata, snapshot: FestivalData) {
        let identity = FestivalIdentity(festivalID: "contract-test", editionID: "new-year")
        let calendar = Calendar(identifier: .gregorian)
        let anchor = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let day = FestivalDay(date: ProgramDay(id: "opening", year: 2027, month: 1, day: 1,
            start: anchor.timeIntervalSince1970, end: anchor.addingTimeInterval(26 * 3600).timeIntervalSince1970),
            titles: nil)
        let start = anchor.addingTimeInterval(25 * 3600)
        let metadata = FestivalMetadata(
            festival: identity.core, names: text("Test"), editionKind: .regular,
            programRules: ProgramRules(zone: calendar.timeZone.identifier, boundaryHour: 0, earliestDate: nil,
                defaultLanguage: "fr", includesAreas: false, includesAdmission: false, automaticPlanning: false),
            links: [], notices: [],
            userDataPolicy: FestivalUserDataPolicy(savedEvents: .editable, artistRatings: .editable, artistNotes: .readOnly),
            editionTitles: text("Winter"), presentation: FestivalPresentation(logo: nil, accentColorHex: nil),
            rangeStart: nil, rangeEnd: nil, programFormat: nil)
        let artist = TestFixtures.artist(id: 1, name: "Artist")
        let stage = Stage(id: .text("courtyard"), name: text("Cour"), reference: "C")
        var event = Event(id: 1, startDate: start, knownDate: start, stage: stage, artist: artist, durationMinutes: 25,
            timeZone: calendar.timeZone)
        event = event.replacing(programDay: day)
        var data = FestivalData(artists: [artist], areas: [], stages: [stage], events: [event],
            days: [day], identity: identity)
        data.provenance = FestivalDataProvenance(source: .preview, dataUpdatedAt: nil, refreshCheckedAt: nil)
        return (metadata, data)
    }

    private func text(_ value: String) -> LocalizedText { ["fr": value] }
}

private extension FestivalData {
    func replacing(
        artists: [Artist]? = nil, events: [Event]? = nil, identity: FestivalIdentity? = nil,
        features: FestivalFeatures? = nil
    ) -> FestivalData {
        FestivalData(artists: artists ?? self.artists, areas: areas, stages: stages,
            events: events ?? self.events, festivalYear: festivalYear, days: days,
            identity: identity ?? self.identity, features: features ?? self.features)
    }
}

private struct ContractSource: FestivalDataProviding {
    let snapshot: FestivalData

    func loadBundledData() -> FileLoadingResult<FestivalProgramInput> {
        .loaded(FestivalProgramInput(fixture: snapshot))
    }
}
