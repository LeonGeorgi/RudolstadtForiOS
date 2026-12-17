package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.discovery.LocalizedContent
import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.ProgramTransitions
import de.leongeorgi.rudolstadt.planning.RecommendationPlanner
import de.leongeorgi.rudolstadt.planning.Transfer
import de.leongeorgi.rudolstadt.planning.TransferEstimator
import de.leongeorgi.rudolstadt.planning.TransitionPolicy
import de.leongeorgi.rudolstadt.planning.TransitionStatus
import de.leongeorgi.rudolstadt.planning.WalkingDistanceMatrix
import de.leongeorgi.rudolstadt.profile.ArtistNote
import de.leongeorgi.rudolstadt.profile.ArtistPreference
import de.leongeorgi.rudolstadt.profile.PersonalProfile
import de.leongeorgi.rudolstadt.profile.ProfileMutation
import de.leongeorgi.rudolstadt.profile.ProfileReducer
import de.leongeorgi.rudolstadt.profile.ProfileVersion
import kotlin.test.*
import kotlinx.serialization.json.*

class CoreTests {
    private fun event(
        id: Int,
        start: Double?,
        artist: Int = id,
        place: String? = "n:1",
        duration: Int? = null,
    ) =
        ProgramOccurrence(
            id.toLong(),
            start,
            start,
            ProgramPlace(
                place ?: "unknown",
                emptyMap(),
                latitude = 50.0,
                longitude = 11.0,
                typeCode = 1,
                isMetadataAvailable = place != null,
            ),
            ProgramArtist(
                artist.toLong(),
                "Artist",
                false,
                ProgramArtistDetails(ProgramContent(emptyMap())),
            ),
            emptyList(),
            duration?.let { EventDuration(it, false) },
            zoneID = "UTC",
        )

    @Test
    fun durationPreservesPublishedValuesAndMarksEstimates() {
        val result =
            DurationResolver.resolve(
                listOf(event(1, 0.0), event(2, 1800.0, duration = 45), event(3, 7200.0))
            )
        assertEquals(EventDuration(30, true), result[1L])
        assertEquals(EventDuration(45, false), result[2L])
        assertEquals(EventDuration(60, true), result[3L])
    }

    @Test
    fun durationEstimatesKeepShortGapsAndCapLongBreaks() {
        val minutes =
            listOf(
                0.5 to null,
                18.9 to 18,
                31.0 to 31,
                45.0 to 45,
                61.0 to 60,
                180.0 to 90,
                300.0 to 90,
                301.0 to 60,
            )
        for ((gap, expected) in minutes) {
            val durations = DurationResolver.resolve(listOf(event(1, 0.0), event(2, gap * 60)))
            assertEquals(expected, durations[1L]?.minutes, "gap $gap")
        }
    }

    @Test
    fun unknownTimeAndPlaceDoNotReceiveInventedDurations() {
        assertTrue(
            DurationResolver.resolve(listOf(event(1, null), event(2, 0.0, place = null))).isEmpty()
        )
    }

    @Test
    fun graphUsesShortestPathsAndRejectsInvalidDistances() {
        val matrix =
            WalkingDistanceMatrix(
                mapOf("a" to mapOf("b" to 100.0, "bad" to Double.NaN), "b" to mapOf("c" to 150.0))
            )
        assertEquals(250.0, matrix.distance("c", "a"))
        assertNull(matrix.distance("a", "c", setOf("a", "c")))
        assertFalse("bad" in matrix.placeIDs)
    }

    @Test
    fun matrixKeepsSmallestUndirectedEdge() {
        val matrix =
            WalkingDistanceMatrix(mapOf("a" to mapOf("b" to 100.0), "b" to mapOf("a" to 80.0)))
        assertEquals(80.0, matrix.distance("a", "b"))
    }

    @Test
    fun transferUsesKnownRouteAndRoundsUpMinutes() {
        val locations =
            listOf(
                ProgramPlace("n:1", emptyMap(), latitude = 50.0, longitude = 11.0),
                ProgramPlace("n:2", emptyMap(), latitude = 50.0001, longitude = 11.0),
            )
        val estimator =
            TransferEstimator(
                locations,
                WalkingDistanceMatrix(mapOf("n:1" to mapOf("n:2" to 161.0))),
            )
        assertEquals(Transfer(161.0, 3, "knownRoute"), estimator.estimate("n:1", "n:2"))
        assertEquals(Transfer(0.0, 0, "sameStage"), estimator.estimate("n:1", "n:1"))
    }

    @Test
    fun sameNumericAndTextIDsRemainDistinct() {
        assertNull(
            TransferEstimator(emptyList(), WalkingDistanceMatrix(emptyMap())).estimate("n:1", "t:1")
        )
    }

    @Test
    fun estimatedWalkDoesNotBlockRecommendationsButWarnsForSavedEvents() {
        val a = event(1, 0.0)
        val b = event(2, 3600.0)
        val transfer = Transfer(1000.0, 15, "directCoordinateEstimate")
        assertEquals(
            TransitionStatus.UNKNOWN,
            ProgramTransitions.assess(a, 60, b, 60, TransitionPolicy.recommendation) { _, _ ->
                    transfer
                }
                .status,
        )
        assertEquals(
            TransitionStatus.IMPOSSIBLE,
            ProgramTransitions.assess(a, 60, b, 60, TransitionPolicy.savedEventWarning) { _, _ ->
                    transfer
                }
                .status,
        )
    }

    @Test
    fun overlapsBlockEvenWithoutKnownTransfer() {
        assertEquals(
            TransitionStatus.IMPOSSIBLE,
            ProgramTransitions.assess(
                    event(1, 0.0),
                    60,
                    event(2, 1800.0),
                    60,
                    TransitionPolicy.recommendation,
                    { _, _ -> null },
                )
                .status,
        )
    }

    @Test
    fun programDayIdentitySeparatesEqualDayNumbersAcrossMonths() {
        val a =
            event(1, 0.0)
                .copy(
                    assignedDay = OccurrenceDay(ProgramDay("2026-06-04", 2026, 6, 4, 0.0, 86400.0))
                )
        val b =
            event(2, 0.0)
                .copy(
                    assignedDay = OccurrenceDay(ProgramDay("2026-07-04", 2026, 7, 4, 0.0, 86400.0))
                )
        assertEquals(
            TransitionStatus.NOT_APPLICABLE,
            ProgramTransitions.assess(a, 60, b, 60, TransitionPolicy.recommendation) { _, _ ->
                    null
                }
                .status,
        )
    }

    @Test
    fun recommendationRespectsSavedArtistsAndFutureDates() {
        val events =
            listOf(
                event(1, 0.0),
                event(2, 7200.0, artist = 1),
                event(3, 14400.0, artist = 2),
                event(4, -7200.0, artist = 3),
            )
        val planner =
            RecommendationPlanner(events, listOf(1L), mapOf(1L to 3, 2L to 2, 3L to 3), 0.0)
        assertEquals(listOf(3L), planner.generate())
    }

    @Test
    fun missingRoutesAreLookedUpOncePerDirection() {
        val checks = mutableListOf<Pair<String, String>>()
        val events =
            listOf(
                event(1, 36000.0, place = "a"),
                event(2, 43200.0, place = "b"),
                event(3, 50400.0, place = "a"),
                event(4, 57600.0, place = "b"),
            )
        val planner =
            RecommendationPlanner(
                events,
                emptyList(),
                events.associate { it.artist.artistID to 3 },
                0.0,
                transfer = { from, to ->
                    checks.add(Pair(from, to))
                    null
                },
            )
        planner.generate()
        assertEquals(4, checks.size)
        assertEquals(setOf("a" to "b", "a" to "a", "b" to "a", "b" to "b"), checks.toSet())
    }

    @Test
    fun requiredMissingTransfersDoNotProducePlausibleSchedules() {
        val planner =
            RecommendationPlanner(
                listOf(event(1, 0.0), event(2, 7200.0)),
                listOf(1L),
                mapOf(2L to 3),
                0.0,
                eligibleIDs = setOf(1L, 2L),
            )
        assertTrue(planner.generate().isEmpty())
    }

    @Test
    fun profileMutationsRetainUnrelatedStateAndNormalizeOrder() {
        val original =
            PersonalProfile(
                "Me",
                30.0,
                listOf(3L, 1L, 3L),
                listOf(ArtistPreference(1, -1, "star")),
                listOf(ArtistNote(3, "Keep")),
            )
        val changed = ProfileReducer.apply(original, ProfileMutation.SetArtistRating(1, rating = 2))
        assertEquals(listOf(1L, 3L), changed.savedEventIDs)
        assertEquals(listOf(ArtistPreference(1, 2)), changed.artistPreferences)
        assertEquals(original.artistNotes, changed.artistNotes)
    }

    @Test
    fun noteDeletionAndUnsavingAreExplicit() {
        val original =
            PersonalProfile(null, 30.0, listOf(2L), artistNotes = listOf(ArtistNote(2, "text")))
        val deleted =
            ProfileReducer.apply(original, ProfileMutation.SetArtistNote(2, text = "  \n "))
        assertTrue(deleted.artistNotes.isEmpty())
        assertTrue(
            ProfileReducer.apply(deleted, ProfileMutation.ToggleSavedEvent(2))
                .savedEventIDs
                .isEmpty()
        )
    }

    @Test
    fun dateParsingIsStrictAndIndependentOfDeviceZone() {
        assertNull(FestivalTime.parse("31.02.2026", "dd.MM.yyyy", "Europe/Berlin"))
        assertNull(FestivalTime.parse("29.03.2026 02:30", "dd.MM.yyyy HH:mm", "Europe/Berlin"))
        assertEquals(
            7200.0,
            FestivalTime.parse("04.07.2026 12:00", "dd.MM.yyyy HH:mm", "UTC")!! -
                FestivalTime.parse("04.07.2026 12:00", "dd.MM.yyyy HH:mm", "Europe/Berlin")!!,
        )
    }

    @Test
    fun earlyMorningBelongsToPreviousFestivalDay() {
        val now = FestivalTime.parse("05.07.2026 04:59", "dd.MM.yyyy HH:mm", "Europe/Berlin")!!
        val calendar = FestivalCalendar(FestivalDefinitions.rudolstadt(2026, false).programRules)
        val firstDay = calendar.dayFor(event(1, now))
        assertSame(firstDay, calendar.dayFor(event(3, now - 60)))
        assertEquals(5, calendar.dayFor(event(2, now + 60))?.date?.day)
        val days = calendar.days
        assertEquals(4, FestivalDays.current(days, now)?.day)
        assertEquals(5, FestivalDays.current(days, now + 60)?.day)
        assertNull(FestivalDays.current(days, now - 365 * 86400))
        assertNull(FestivalDays.current(days, days.last().end))
    }

    @Test
    fun dayBoundariesRespectClockChangesAndDoNotShiftUnknownTimes() {
        val calendar = FestivalCalendar(FestivalDefinitions.rudolstadt(2026, false).programRules)
        val midnight = FestivalTime.parse("29.03.2026", "dd.MM.yyyy", "Europe/Berlin")!!
        val previous = assertNotNull(calendar.dayFor(event(1, midnight))).date
        val unknownTime = event(2, null).copy(knownDateTimestamp = midnight)
        assertEquals(29, calendar.dayFor(unknownTime)?.date?.day)
        assertEquals(28, previous.day)
        assertEquals(23 * 3600.0, previous.end - previous.start)
        assertNull(calendar.dayFor(event(3, null)))
    }

    @Test
    fun apiTimestampPreservesMicrosecondsAndRejectsBadZones() {
        val base =
            FestivalTime.parse("2026-07-04 12:00:00", "yyyy-MM-dd HH:mm:ss", "Europe/Berlin")!!
        assertEquals(
            base + .123456,
            FestivalTime.apiTime("2026-07-04 12:00:00.123456", "Europe/Berlin"),
        )
        assertNull(FestivalTime.apiTime("2026-07-04 12:00:00.000000", "bad-zone"))
        assertNull(FestivalTime.apiTime("2026-07-04 12:00.000000", "Europe/Berlin"))
        assertNull(FestivalTime.parse("2026-07-04 12:00:00", "yyyy-MM-dd HH:mm", "Europe/Berlin"))
    }

    @Test
    fun localizationFallsBackByRegionThenDefaultThenStableOrder() {
        assertEquals(
            "Bonjour",
            LocalizedContent.resolve(mapOf("fr" to "Bonjour", "en" to "Hello"), "fr_CA", "en"),
        )
        assertEquals(
            "Hello",
            LocalizedContent.resolve(mapOf("fr" to "Bonjour", "en" to "Hello"), "ja", "en"),
        )
    }

    @Test
    fun htmlNumericEntitiesPreserveEmojiAndInvalidScalars() {
        assertEquals(
            "🎵 & invalid: &#xD800;",
            TextFormatting.decodeCharacterReferences("&#x1F3B5; &#38; invalid: &#xD800;"),
        )
    }

    @Test
    fun sourceRetainsIdentifiableEventsWithMissingReferences() {
        val root =
            Json.parseToJsonElement(
                    """{"artists":[],"areas":[],"stages":[],"tags":[],"events":[{"id":12}]}"""
                )
                .jsonObject
        val program = RudolstadtSource(2026) { it }.convert(RudolstadtPayloads.decode(root), JsonObject(emptyMap()))
        assertEquals(-12L, program.artists.single().artistID)
        assertFalse(program.artists.single().isMetadataAvailable)
        assertNull(program.events.single().startTimestamp)
    }

    @Test
    fun liveEventsShareMissingReferencesAndIgnoreUnknownTags() {
        val payload = RudolstadtPayloads.decode(
            """{"areas":[],"artists":[],"stages":[],"tags":[],"events":[
                {"id":1,"artist":30,"stage":40,"tags":[7]},
                {"id":2,"artist":30,"stage":40}
            ]}"""
        )
        val program = RudolstadtSource(2026) { it }.convert(payload, JsonObject(emptyMap()))
        assertEquals(2, program.events.size)
        for (event in program.events) {
            assertSame(program.artists.single(), event.artist)
            assertSame(program.places.single(), event.stage)
            assertFalse(event.artist.isMetadataAvailable)
            assertFalse(event.stage.isMetadataAvailable)
            assertTrue(event.tags.isEmpty())
        }
    }

    @Test
    fun archiveRejectsBrokenReferences() {
        val sources = BundledSources { it }
        val input = """{"year":2025,"schemaVersion":1,"areas":[{"id":1}],"tags":[{"id":7}],
            "artists":[{"id":30,"type":1,"name":"Act"}],"stages":[{"id":40,"area":1}],
            "events":[{"id":1,"artist":30,"stage":40,"tags":[7],"day":5,"time":"19:30"}]}"""
        assertNotNull(sources.archive(input, 2025).program)
        for (broken in listOf(
            input.replace("\"artist\":30", "\"artist\":99"),
            input.replace("\"stage\":40", "\"stage\":99"),
            input.replace("[7]", "[99]"),
        )) {
            assertEquals("invalidData", sources.archive(broken, 2025).error)
        }
    }

    @Test
    fun sourceCountsDuplicateAndMalformedRecords() {
        val root =
            Json.parseToJsonElement(
                    """{"artists":[{"id":1},{"id":1},{"name":"bad"}],"areas":[],"stages":[],"tags":[],"events":[],"omittedRecordCount":2}"""
                )
                .jsonObject
        assertEquals(
            5,
            RudolstadtSource(2026) { it }.convert(RudolstadtPayloads.decode(root), JsonObject(emptyMap())).omittedRecordCount,
        )
    }

    @Test
    fun nonFiniteCoordinatesCannotProvideAWalkingEstimate() {
        val value =
            TransferEstimator(
                listOf(
                    ProgramPlace("a", emptyMap()),
                    ProgramPlace("b", emptyMap(), latitude = 50.7, longitude = 11.3),
                ),
                WalkingDistanceMatrix(emptyMap()),
            )
        assertNull(value.estimate("a", "b"))
    }

    @Test
    fun cancelledPlanningDoesNotPublishAPartialSchedule() {
        val planner =
            RecommendationPlanner(listOf(event(1, 0.0)), emptyList(), mapOf(1L to 3), 0.0) { true }
        assertTrue(planner.generate().isEmpty())
    }

    @Test
    fun profileVersionsOrderEqualTimestampsByChangeID() {
        assertTrue(ProfileVersion(1.0, "c") > ProfileVersion(1.0, "b"))
    }

    @Test
    fun malformedLocalizedRecordsAreCountedBeforeDuplicateIDs() {
        val root =
            Json.parseToJsonElement(
                    """{"artists":[],"areas":[{"id":1,"title":"Park","title_en":"Park"},{"id":1,"title":"broken"}],"stages":[],"tags":[{"id":2,"title":"broken"}],"events":[]}"""
                )
                .jsonObject
        val payload = RudolstadtPayloads.decode(root)
        val program = RudolstadtSource(2026) { it }.convert(payload, JsonObject(emptyMap()))
        assertEquals(1, program.areas.size)
        assertTrue(payload.root.getValue("tags").jsonArray.isEmpty())
        assertEquals(2, program.omittedRecordCount)
    }
}
