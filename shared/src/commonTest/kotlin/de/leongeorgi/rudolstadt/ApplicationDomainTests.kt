package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.news.*
import de.leongeorgi.rudolstadt.planning.*
import de.leongeorgi.rudolstadt.preparation.*
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlin.test.*

class ApplicationDomainTests {
    @Test
    fun onlyBookmarksAndRatingsChangeProfileInputsToPlanning() {
        val original =
            PersonalProfile(
                savedEventIDs = listOf(1, 2),
                artistPreferences = listOf(ArtistPreference(7, -1, "star")),
            )
        val state = ProfileState(original)
        val edited =
            original.copy(
                savedEventIDs = listOf(2, 1),
                badgeName = "New name",
                artistNotes = listOf(ArtistNote(7, "private")),
                artistPreferences = listOf(ArtistPreference(7, -1, "heart")),
            )
        val removed = original.copy(savedEventIDs = listOf(2))
        val rated = original.copy(artistPreferences = listOf(ArtistPreference(7, 3)))
        assertTrue(state.hasSamePlanningInputs(ProfileState(edited)))
        assertFalse(state.hasSamePlanningInputs(ProfileState(removed)))
        assertFalse(state.hasSamePlanningInputs(ProfileState(rated)))
    }

    @Test
    fun newsWirePreservesOldCacheKeysAndTheSourceClock() {
        val source =
            """[{"id":4294967297,"title":"A &amp; B","language":"de","teaser":"&lt;x&gt;","text":"&#34;Hi&#34;","time":{"date":"2026-07-03 23:15:00.123456","timezone_type":3,"timezone":"Europe/Berlin"}}]"""
        val record = NewsWire.decode(source).single()
        val message = record.message()
        assertEquals(4294967297L, message.newsID)
        assertEquals(
            "A &amp; B",
            message.shortDescription,
        ) // Named entities retain the old HTML-rendering contract.
        assertEquals("03.07.2026", message.dateAsString)
        assertEquals("23:15", message.timeAsString)
        assertEquals("\"Hi\"", message.content)
        assertEquals(listOf(record), NewsWire.decode(NewsWire.encode(listOf(record))))
        assertTrue("timezone_type" in NewsWire.encode(listOf(record)))
        assertFails { NewsWire.decode("{}") }
        assertNull(NewsTime("bad", 3, "Europe/Berlin").timestamp)
    }

    @Test
    fun profileImportRetainsVersionedDeletions() {
        val profile =
            PersonalProfile(
                savedEventIDs = listOf(8),
                artistPreferences = listOf(ArtistPreference(9, 3)),
            )
        val deletedVersion = ProfileVersion(100.25, "delete")
        val changes =
            ProfileRecords.changes(
                profile,
                listOf(ProfileRecordVersion("note:42", deletedVersion)),
                -100.0,
            ) {
                "hash:$it"
            }
        assertEquals(listOf("event:8", "note:42", "rating:9"), changes.map { it.key })
        assertTrue(changes.single { it.key == "note:42" }.value.isDeleted)
        assertEquals(deletedVersion, changes.single { it.key == "note:42" }.version)
        assertEquals("legacy:hash:event:true", changes.first().version.changeID)
    }

    @Test
    fun rebuildingAProfileAppliesDeletionsAndOrdersTheRemainingValues() {
        val version = ProfileVersion(1.0, "test")
        fun record(value: ProfileRecordValue) = OwnProfileRecord(value.key, version, value)
        val records =
            listOf(
                record(ProfileRecordValue("event", 8, isSaved = true)),
                record(ProfileRecordValue("event", 7, isSaved = true)),
                record(ProfileRecordValue("rating", 7, rating = 2)),
                record(ProfileRecordValue("note", 7, noteText = "private")),
                record(ProfileRecordValue("event", 7)),
                record(ProfileRecordValue("rating", 7)),
                record(ProfileRecordValue("note", 7)),
                record(ProfileRecordValue("event", 2, isSaved = true)),
                record(ProfileRecordValue("rating", 2, rating = -1, iconName = "star")),
                record(ProfileRecordValue("note", 2, noteText = "  original  ")),
                OwnProfileRecord("profile", version, badgeName = "  Ada ", hue = -30.0),
            )
        assertEquals(
            PersonalProfile(
                badgeName = "Ada",
                badgeHue = 330.0,
                savedEventIDs = listOf(2, 8),
                artistPreferences = listOf(ArtistPreference(2, -1, "star")),
                artistNotes = listOf(ArtistNote(2, "  original  ")),
            ),
            OwnProfileData.profile(records),
        )
    }

    @Test
    fun schedulePresentationOwnsLoadingFailuresAndSavedEventFiltering() {
        val occurrence = event(1, 0)
        val profile = ProfileState(PersonalProfile(savedEventIDs = listOf(1)))
        val loading = RecommendationState()
        assertEquals(
            LoadPhase.LOADING,
            SchedulePresentation.shown(listOf(occurrence), "optimal", profile, loading).phase,
        )
        val failed =
            SchedulePresentation.shown(
                listOf(occurrence),
                "optimal",
                profile,
                RecommendationState(LoadPhase.FAILED),
            )
        assertEquals(LoadPhase.FAILED, failed.phase)
        assertEquals("couldNotLoadFromFile", failed.failure)
        val shown = SchedulePresentation.shown(listOf(occurrence), "interesting", profile, loading)
        assertEquals(LoadPhase.READY, shown.phase)
        assertSame(occurrence, shown.events.single())
    }

    @Test
    fun unsavingAConcertKeepsItsRowUntilTheReplacementPlanDecidesWhetherToRecommendIt() {
        for (remainsRecommended in listOf(true, false)) {
            val events = listOf(event(1, 0), event(2, 60), event(3, 120))
            val model = RecommendationViewModel()
            model.complete(model.beginRefresh(), listOf(2), 100.0, savedEventIDs = listOf(1))
            val removed = ProfileState(PersonalProfile())
            model.inputsChanged()

            fun shown(profile: ProfileState = removed, filter: String = "optimal"): List<Long> {
                val state = SchedulePresentation.shown(events, filter, profile, model.current)
                assertEquals(LoadPhase.READY, state.phase)
                return state.events.map { it.eventID }
            }

            // Preserve the full previous plan during both debounce and calculation.
            assertEquals(listOf(1L, 2L), shown())
            assertTrue(shown(filter = "saved").isEmpty())
            val added = ProfileState(PersonalProfile(savedEventIDs = listOf(3)))
            assertEquals(listOf(1L, 2L, 3L), shown(added))
            val request = model.beginRefresh()
            assertEquals(listOf(1L, 2L), shown())

            val replacement = if (remainsRecommended) listOf(1L, 2L) else listOf(2L)
            model.complete(request, replacement, 101.0, emptyList())
            assertEquals(replacement, shown())
            assertTrue(model.current.savedEventIDs.isEmpty())
        }
    }

    @Test
    fun aPlanWithoutRetainedBookmarksUsesTheLatestSavesDuringRecalculation() {
        val events = listOf(event(1, 0), event(2, 60))
        val model = RecommendationViewModel()
        model.complete(model.beginRefresh(), listOf(2), 100.0, savedEventIDs = emptyList())
        model.inputsChanged()
        fun shown(profile: ProfileState) =
            SchedulePresentation.shown(events, "optimal", profile, model.current).events.map {
                it.eventID
            }

        assertEquals(
            listOf(1L, 2L),
            shown(ProfileState(PersonalProfile(savedEventIDs = listOf(1)))),
        )
        assertEquals(listOf(2L), shown(ProfileState()))
        model.beginRefresh()
        assertEquals(listOf(2L), shown(ProfileState()))
    }

    private val place =
        ProgramPlace("n:1", mapOf("de" to "Bühne"), latitude = 50.7, longitude = 11.3, typeCode = 1)

    private fun event(id: Long, minutes: Int, artist: Long = id): ProgramOccurrence =
        ProgramOccurrence(
            id,
            1783094400.0 + minutes * 60,
            1783036800.0,
            place,
            ProgramArtist(
                artist,
                "Artist $artist",
                false,
                ProgramArtistDetails(ProgramContent(emptyMap())),
            ),
            emptyList(),
            EventDuration(60, false),
        )

    @Test
    fun recommendationsUseSharedTransferSourcesAndKeepSavedEventsOutOfSuggestions() {
        val first = event(4294967297, 0)
        val second = event(4294967298, 120)
        val program =
            FestivalProgram(
                listOf(first.artist, second.artist),
                emptyList(),
                listOf(place),
                listOf(first, second),
                0,
                2026,
            )
        val transfers =
            TransferEstimator(
                listOf(PlaceLocation(place.placeKey, place.latitude, place.longitude)),
                WalkingDistanceMatrix(emptyMap()),
            )
        val result =
            ProgramRecommendations.build(
                program,
                listOf(first.eventID),
                mapOf(second.artist.artistID to 3),
                0.0,
                null,
                transfers,
            ) {
                false
            }
        assertEquals(listOf(second.eventID), result)
        val model = RecommendationViewModel()
        val token = model.beginRefresh()
        model.inputsChanged()
        model.complete(token, result, 0.0, emptyList())
        assertEquals(LoadPhase.LOADING, model.current.phase)
        model.disable()
        assertEquals(LoadPhase.READY, model.current.phase)
        assertTrue(model.current.eventIDs.isEmpty())
        model.unavailable()
        assertEquals(LoadPhase.FAILED, model.current.phase)
        model.reset()
        assertEquals(LoadPhase.LOADING, model.current.phase)
    }

    @Test
    fun planFactsIncludeNonAdjacentOverlapsAndChooseDeterministicTransitions() {
        val events = listOf(
            event(1, 0).copy(eventDuration = EventDuration(180, false)),
            event(2, 30).copy(eventDuration = EventDuration(30, true)),
            event(3, 90).copy(eventDuration = EventDuration(30, false)),
            event(4, 240),
        )
        val transfers = TransferSource { _, _ -> Transfer(0.0, 0, "sameStage") }
        val facts = PlanFactsCalculator.calculate(events, 60, transfers)
        assertEquals(
            listOf(1L to 2L, 1L to 3L),
            facts.overlaps.map { it.firstEventID to it.secondEventID },
        )
        assertEquals(1, facts.transitions.size)
        assertEquals(1L, facts.transitions.single().firstEventID)
        assertEquals(4L, facts.transitions.single().secondEventID)
        assertEquals(
            facts,
            PlanFactsCalculator.calculate(events.reversed(), 60, transfers),
        )
    }

    @Test
    fun preparationRetainsSupplementaryLinksAndDisabledFeatures() {
        val occurrence = event(1, 0)
        val program =
            FestivalProgram(
                listOf(occurrence.artist),
                emptyList(),
                emptyList(),
                listOf(occurrence),
                0,
                2026,
            )
        val link = ProgramLink("parking", mapOf("en" to "Parking"), "https://example.com")
        val extra =
            ProgramSupplementaryPlace(
                place,
                ProgramContent(mapOf("en" to "Note")),
                null,
                null,
                listOf(link),
            )
        val prepared =
            ProgramPreparation.prepare(
                program,
                ProgramRules("Europe/Berlin", 5, null, "de", false, false, false),
                ArtistResources(null, emptyMap(), emptyList(), { it }, { url, _ -> url }),
                PlaceResources(WalkingDistanceMatrix(emptyMap()), listOf(extra), emptyList()),
                ProgramTagPolicy(null, emptySet(), emptyMap(), emptyMap()),
            )
        val parking = RudolstadtContent.parking(localize = { key, language -> "$key/$language" })
        assertEquals(
            listOf("t:parking-raiffeisen", "t:parking-correns"),
            parking.map { it.place.placeKey },
        )
        assertEquals(50.723778, parking.first().coordinate!!.latitude)
        assertEquals("parking", parking.first().category!!.categoryID)
        assertNull(parking.first().category!!.systemImageName)
        val signed = RudolstadtContent.parking({ key, _ -> key }, symbol = "parkingsign.circle")
        assertEquals("parkingsign.circle", signed.first().category!!.systemImageName)
        val information = RudolstadtContent.information { key, language -> "$key/$language" }
        assertEquals(listOf("park-and-ride", "bus"), information.map { it.pageID })
        assertEquals("car", information.first().iconKind)
        assertEquals(
            "https://auskunft.kombus-online.eu/widget/tff/?tpl=165D206D86C",
            information.last().webURL,
        )
        val tags = RudolstadtContent.eventTags()
        assertEquals(setOf("Bühne", "Straßenmusik"), tags.hiddenTimelineNames)
        assertTrue(tags.titleOverrides.isEmpty())
        assertNull(prepared.planning)
        assertTrue(prepared.program.areas.isEmpty())
        assertTrue(prepared.locations.admission.isEmpty())
        assertEquals(listOf(link), prepared.locations.links[place.placeKey])
        assertEquals(
            EditionKind.ARCHIVE,
            FestivalDefinitions.rudolstadt(2025, true).editionKind,
        )
        assertEquals(
            UserDataAccess.EDITABLE,
            FestivalDefinitions.rudolstadt(2025, true).userDataPolicy.savedEvents,
        )
        val archivePolicy = FestivalDefinitions.rudolstadt(2025, true).userDataPolicy
        assertEquals(UserDataAccess.EDITABLE, archivePolicy.artistRatings)
        assertEquals(UserDataAccess.READ_ONLY, archivePolicy.artistNotes)
    }
}
