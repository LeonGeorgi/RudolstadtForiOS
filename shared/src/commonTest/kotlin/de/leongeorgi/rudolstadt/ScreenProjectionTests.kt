package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.discovery.*
import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.*
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlin.test.*

class ScreenProjectionTests {
    private fun url(
        path: List<String>,
        query: List<MediaParameter> = emptyList(),
        host: String = "music.apple.com",
        scheme: String = "https",
    ) = MediaURLParts(scheme, host, path, query)

    @Test
    fun mediaReferencesRetain64BitIDsAndAlbumTrackOverrides() {
        val reference =
            assertNotNull(
                MediaLinks.music(
                    url(
                        listOf("de", "album", "Name", "4294967297"),
                        listOf(MediaParameter("i", "4294967298")),
                    )
                )
            )
        assertEquals(MusicKind.SONG, reference.kind)
        assertEquals(4294967298L, reference.catalogID)
        assertEquals("DE", reference.lookupParameters.last().value)
        assertNull(MediaLinks.music(url(listOf("de", "artist", "1"), host = "example.com")))
        assertNull(MediaLinks.music(url(listOf("de", "artist", "1"), scheme = "http")))
        assertNull(MediaLinks.music(url(listOf("de", "song", "-1"))))
        assertEquals(
            "50",
            MusicReference(MusicKind.ARTIST, 1, "de")
                .lookupParameters
                .single { it.name == "limit" }
                .value,
        )
    }

    @Test
    fun musicLookupKeepsTheFirstExactMatchAndRejectsMalformedResponses() {
        val source =
            """{"results":[{"kind":"song","artistId":8,"trackName":"Wrong","artistName":"Other","previewUrl":"https://wrong"},{"kind":"song","artistId":4294967297,"trackName":"Right","artistName":"Artist","previewUrl":"https://right"}]}"""
        val reference = MusicReference(MusicKind.ARTIST, 4294967297, "de")
        assertEquals("Right", MusicPreviews.select(source, reference) { true }?.trackName)
        assertNull(MusicPreviews.select(source, reference.copy(catalogID = 9)) { true })
        assertFails { MusicPreviews.select("{}", reference) { true } }
        assertFails { MusicPreviews.select(source, reference) { false } }
    }

    @Test
    fun curatedPreviewChoiceRetainsDisabledAndSongOnlyOverrides() {
        val artist = url(listOf("de", "artist", "1"))
        val song = url(listOf("de", "song", "2"))
        val links =
            CuratedArtistLinks(
                appleMusicURL = "artist",
                preview = MusicPreviewKind.SONG_URL,
                previewURL = "song",
            )
        val parse: (String) -> MediaURLParts? = { if (it == "song") song else artist }
        assertEquals(2L, MediaLinks.previewReference(links, parse)?.catalogID)
        assertNull(
            MediaLinks.previewReference(links.copy(preview = MusicPreviewKind.DISABLED), parse)
        )
        assertNull(MediaLinks.previewReference(links.copy(previewURL = "artist"), parse))
        assertEquals(
            1L,
            MediaLinks.previewReference(links.copy(previewURL = null), parse)?.catalogID,
        )
    }

    @Test
    fun youtubeRecognizesShortEmbedLiveAndQueryForms() {
        for (parts in
            listOf(
                url(listOf("abc_9-z"), host = "youtu.be"),
                url(listOf("watch"), listOf(MediaParameter("v", "abc_9-z")), "www.youtube.com"),
                url(listOf("embed", "abc_9-z"), host = "youtube-nocookie.com"),
                url(listOf("live", "abc_9-z"), host = "youtube.com"),
            )) {
            assertEquals("abc_9-z", MediaLinks.youtube(parts))
        }
        assertNull(MediaLinks.youtube(url(listOf("watch"), host = "example.com")))
    }

    private fun time(value: String): Double =
        FestivalTime.parse(value, "yyyy-MM-dd'T'HH:mm", "Europe/Berlin")!!

    private val place =
        ProgramPlace("n:1", mapOf("en" to "Stage"), latitude = 50.7, longitude = 11.3)

    private fun event(
        id: Long,
        start: String?,
        duration: Int? = 60,
        stage: ProgramPlace = place,
        artist: Long = id,
    ) =
        ProgramOccurrence(
            id,
            start?.let(::time),
            time("2026-07-04T00:00"),
            stage,
            ProgramArtist(
                artist,
                "Artist",
                false,
                ProgramArtistDetails(ProgramContent(emptyMap())),
            ),
            emptyList(),
            duration?.let { EventDuration(it, false) },
        )

    @Test
    fun resolvedDurationsRetainLargeIDsAndPublishedDurations() {
        val published = event(136107827955517L, "2026-07-04T12:00", 45)
        val unknown = event(136107827955518L, "2026-07-04T13:00", null)
        val resolved = DurationResolver.withDurations(listOf(published, unknown))
        assertSame(published, resolved.first())
        assertEquals(unknown.eventID, resolved.last().eventID)
        assertEquals(EventDuration(60, true), resolved.last().eventDuration)
    }

    @Test
    fun friendsSuggestTheFirstEligibleAppearanceAndRespectCurrentExclusions() {
        val stage = place.copy(typeCode = 1)
        val late = event(1, "2026-07-04T19:00", stage = stage)
        val early = event(2, "2026-07-04T13:00", stage = stage, artist = 1)
        val unknown = event(3, null, stage = stage, artist = 1)
        val discovery =
            FriendDiscovery(listOf(late.artist), listOf(late, early, unknown)) { it.name }
        val friend =
            SharedProfile("friend", "Sam", null, null, 0.0, 2026, listOf(1L, 2L, 3L), emptyList())
        fun suggestions(saved: Set<Long>, rating: Int) =
            discovery.recommendations(
                listOf(friend),
                ProfileState(
                    PersonalProfile(
                        savedEventIDs = saved.toList(),
                        artistPreferences = listOf(ArtistPreference(1, rating)),
                    )
                ),
            )

        val result = suggestions(emptySet(), 0).single()
        assertSame(late.artist, result.artist)
        assertSame(early, result.contributions.single().event)
        assertEquals(2L, result.highlightedEventID)
        assertTrue(suggestions(setOf(3L), 0).isEmpty())
        assertTrue(suggestions(emptySet(), -1).isEmpty())
    }

    @Test
    fun friendProfileKeepsHostOrderAndDoesNotRepeatArtistsWithUndatedConcerts() {
        val first = event(1, "2026-07-04T19:00")
        val unknown = event(2, null)
        val common = event(3, "2026-07-04T12:00")
        val own = ProfileState(PersonalProfile(savedEventIDs = listOf(3L)))
        val rating = ArtistPreference(2, 3)
        val friend =
            SharedProfile("a", "Ada", null, null, 0.0, 2026, listOf(1, 2, 3), listOf(rating))
        val recommendations =
            FriendDiscovery(listOf(unknown.artist), listOf(unknown)) { it.name }
                .recommendations(listOf(friend), own)
        assertEquals(rating, recommendations.single().contributions.single().preference)
        val content =
            FriendProfileContent(
                listOf(unknown, common, first),
                listOf(FriendProfileRating(unknown.artist, rating)),
                own,
            ) {
                recommendations
            }
        assertEquals(listOf(common), content.shared)
        assertEquals(listOf(unknown, first), content.discoveries)
        assertTrue(content.discoveryRatings.isEmpty())
        assertTrue(content.hasDiscoveries)
    }

    @Test
    fun friendProfilePreservesEachSourceOrderAndRejectsAnotherYear() {
        val first = event(1, "2026-07-04T19:00")
        val unknown = event(2, null)
        val catalog = details(listOf(first, unknown))
        val friend =
            SharedProfile(
                "id",
                "Ada",
                null,
                null,
                0.0,
                2026,
                listOf(1, 2, 2, 999),
                listOf(
                    ArtistPreference(1, -1),
                    ArtistPreference(1, 3),
                    ArtistPreference(2, 0),
                    ArtistPreference(999, 3),
                ),
            )
        fun content(order: FriendProfileOrder, source: SharedProfile = friend) =
            catalog.friendProfile(source, ProfileState(), order, { it.name })
        val program = content(FriendProfileOrder.PROGRAM)
        assertEquals(listOf(first, unknown), program.saved)
        assertEquals(listOf(3), program.ratings.map { it.preference.rating })
        assertEquals(program.saved, program.eventsIn(FriendProfileSection.SAVED))
        assertEquals(program.ratings, program.ratingsIn(FriendProfileSection.RATINGS))
        assertTrue(program.ratingsIn(FriendProfileSection.SHARED).isEmpty())
        assertTrue(program.eventsIn(FriendProfileSection.RATINGS).isEmpty())
        assertTrue(program.ratingsIn(FriendProfileSection.DISCOVERIES).isEmpty())
        val original = content(FriendProfileOrder.PROFILE)
        assertEquals(listOf(unknown, unknown, first), original.saved)
        assertEquals(listOf(-1, 3), original.ratings.map { it.preference.rating })
        for (order in FriendProfileOrder.entries) {
            val other = content(order, friend.copy(year = 2025))
            assertTrue(other.saved.isEmpty() && other.ratings.isEmpty() && !other.hasDiscoveries)
        }
    }

    @Test
    fun friendReasonsUseTheStrongestSignalAndTheHostDisplayNamesForTies() {
        val concert = event(1, "2026-07-04T19:00", stage = place.copy(typeCode = 1))
        val preference = ArtistPreference(1, 3, "star")
        val first = SharedProfile("a", "Ada", null, null, 0.0, 2026, listOf(1), listOf(preference))
        val second = first.copy(profileID = "b", title = "Sam")
        val third = first.copy(profileID = "c", saved = emptyList())
        val discovery = FriendDiscovery(listOf(concert.artist), listOf(concert)) { it.name }
        val result =
            discovery
                .recommendations(listOf(first, second, third), ProfileState()) {
                    if (it === first) "Zoe" else it.title
                }
                .single()
        assertEquals(41, result.score)
        assertEquals(
            listOf("b-saved-1", "a-saved-1", "c-rating-1"),
            result.contributions.map { it.key },
        )
        assertSame(second, result.contributions.first().profile)
        assertSame(preference, result.contributions.last().preference)
        assertNull(result.contributions.last().event)
    }

    @Test
    fun timelineAlignsColumnsAndKeepsLongestDuplicateSlotWithoutDrift() {
        val first = event(1, "2026-07-04T12:00", 30)
        val longest = event(2, "2026-07-04T12:00", 90)
        val overlap = event(3, "2026-07-04T12:30", 30)
        val last = event(4, "2026-07-04T14:00", 60)
        val other = event(5, "2026-07-04T13:00", 60, place.copy(placeKey = "n:2"))
        val result =
            ProgramTimeline.build(
                listOf(first, longest, overlap, last, other),
                "Europe/Berlin",
                TimelineLayout.STACKED,
            ) { a, b ->
                a.placeKey < b.placeKey
            }
        assertEquals(listOf(2L, 4L), result.columns.first().events.map { it.eventID })
        assertSame(longest, result.columns.first().events.first())
        val origin = requireNotNull(result.firstStart)
        assertEquals(longest.startTimestamp, origin)
        assertEquals(1800.0, requireNotNull(result.columns.first().events.last().startTimestamp) - origin - 90 * 60)
        assertEquals(3600.0, requireNotNull(result.columns.last().events.first().startTimestamp) - origin)
        assertEquals(time("2026-07-04T15:00"), result.ticks.last())
        assertTrue(
            ProgramTimeline.build(emptyList(), "Europe/Berlin", TimelineLayout.STACKED) { _, _ ->
                    false
                }
                .ticks
                .isEmpty()
        )
    }

    @Test
    fun positionedTilesKeepOverlapsInDrawOrderAndUseTheSameTimeGrid() {
        val events =
            listOf(
                event(370, "2026-07-04T12:30", null),
                event(278, "2026-07-04T12:00", 75),
                event(144, "2026-07-04T12:00", 30),
            )
        fun timeline(layout: TimelineLayout) =
            ProgramTimeline.build(events, "Europe/Berlin", layout) { a, b ->
                a.placeKey < b.placeKey
            }
        val tiles = timeline(TimelineLayout.POSITIONED)
        val stacked = timeline(TimelineLayout.STACKED)
        assertEquals(events, tiles.columns.single().events)
        assertEquals(listOf(278L), stacked.columns.single().events.map { it.eventID })
        assertEquals(time("2026-07-04T13:30"), tiles.ticks.last())
        assertEquals(stacked.ticks, tiles.ticks)
    }

    @Test
    fun festivalTimelineKeepsLogicalDaysAndOmitsOvernightGaps() {
        fun day(id: String, number: Int) =
            OccurrenceDay(
                ProgramDay(id, 2026, 7, number, time("${id}T04:00"), time("${id}T04:00") + 86_400),
                mapOf("en" to id),
            )
        val saturday = day("2026-07-04", 4)
        val sunday = day("2026-07-05", 5)
        val monday = day("2026-07-06", 6)
        val late = event(4294967297, "2026-07-05T01:00", 90).copy(assignedDay = saturday)
        val noon = event(2, "2026-07-05T12:00", 45).copy(assignedDay = sunday)
        val unknown = event(3, null).copy(assignedDay = saturday)
        val events = listOf(noon, unknown, late)
        fun timeline(day: OccurrenceDay) =
            ProgramTimeline.build(
                ProgramSchedule.sections(events, null, day.date.id).scheduled,
                "Europe/Berlin",
                TimelineLayout.STACKED,
            ) { a, b ->
                a.placeKey < b.placeKey
            }
        val first = timeline(saturday)
        val second = timeline(sunday)
        val empty = timeline(monday)
        assertSame(late, first.columns.single().events.single())
        assertSame(noon, second.columns.single().events.single())
        assertEquals(time("2026-07-05T02:30"), first.ticks.last())
        assertEquals(time("2026-07-05T12:00"), second.ticks.first())
        assertTrue(first.ticks.size < 8 && second.ticks.size < 8)
        assertTrue(empty.ticks.isEmpty())
        assertTrue(empty.columns.isEmpty())
        assertEquals(listOf(unknown), ProgramSchedule.unplaced(events))
    }

    @Test
    fun timelineRoundingUsesTheFestivalZoneAndCrossesSummerTime() {
        val start = time("2026-03-29T01:45")
        val end = time("2026-03-29T03:30")
        assertEquals(
            listOf(time("2026-03-29T01:30"), time("2026-03-29T03:00"), end),
            ProgramTimeline.halfHours(start, end, "Europe/Berlin"),
        )
    }

    private val noWalking = TransferSource { _, _ -> Transfer(0.0, 0, "sameStage") }

    private fun details(
        events: List<ProgramOccurrence>,
        places: List<ProgramPlace> = listOf(place),
        transfer: TransferSource = noWalking,
        similarities: ProgramSimilarityCatalog? = null,
    ) = ProgramDetailCatalog(
        FestivalProgram(events.map { it.artist }, emptyList(), places, events, 0, 2026),
        transfer,
        similarities,
    )

    @Test
    fun detailCatalogRetainsProgramOrderAndReactsToChangedSavedEvents() {
        val concert = event(4294967297, "2026-07-04T12:00")
        val first = event(2, "2026-07-04T12:30")
        val second = event(3, "2026-07-04T12:45")
        val sameArtist = event(4, "2026-07-04T12:30", artist = concert.artist.artistID)
        val unknown = event(5, "2026-07-04T12:30", duration = null)
        val events = listOf(concert, first, second, sameArtist, unknown)
        val catalog = details(events)
        assertEquals(listOf(concert, sameArtist), catalog.artistEvents(concert.artist.artistID))
        assertTrue(catalog.artistEvents(-1).isEmpty())
        assertTrue(
            catalog.conflicts(concert.artist.artistID, emptySet()).all { it.events.isEmpty() }
        )
        val saved = linkedSetOf(3L, 5L, 2L, 4L, -1L)
        assertEquals(
            listOf(
                ArtistEventConflicts(concert.eventID, listOf(first, second)),
                ArtistEventConflicts(sameArtist.eventID, listOf(first, second)),
            ),
            catalog.conflicts(concert.artist.artistID, saved),
        )
        assertEquals(
            listOf(first),
            catalog.conflicts(concert.artist.artistID, setOf(2)).first().events,
        )
        assertTrue(
            catalog.conflicts(concert.artist.artistID, emptySet()).all { it.events.isEmpty() }
        )
    }

    @Test
    fun detailCatalogPreservesOvernightDaysAndDoesNotReuseAnotherProgramsGroups() {
        val overnight = event(1, "2026-07-04T02:00")
        val other = event(2, "2026-07-05T12:00", stage = place.copy(placeKey = "n:2"))
        val catalog = details(listOf(overnight, other))
        assertEquals(
            listOf(PlaceDayEvents("2026-07-03", listOf(overnight))),
            catalog.placeDays(place.placeKey),
        )
        assertEquals(
            "2026-07-03",
            catalog.initialPlaceDay(place.placeKey, null, emptyList(), clock),
        )
        assertTrue(catalog.placeDays("missing").isEmpty())
        val replacement = details(listOf(other))
        assertTrue(replacement.placeDays(place.placeKey).isEmpty())
        assertEquals(listOf(other), replacement.artistEvents(other.artist.artistID))
    }

    @Test
    fun detailCatalogBuildsNearbyPlacesOnlyWhenRequestedAndReusesThem() {
        var requests = 0
        val places = (1..3).map { place.copy(placeKey = "n:$it") }
        val catalog =
            details(
                emptyList(),
                places,
                TransferSource { _, _ ->
                    requests++
                    Transfer(80.0, 5, "knownRoute")
                },
            )
        assertEquals(0, requests)
        assertEquals(2, catalog.nearby("n:1").size)
        assertEquals(2, requests)
        assertEquals(2, catalog.nearby("n:1").size)
        assertEquals(2, requests)
        assertTrue(catalog.nearby("missing").isEmpty())
    }

    @Test
    fun detailCatalogResolvesRankedSimilaritiesToTheOriginalVisibleModels() {
        val events = (1L..4L).map { event(it, "2026-07-04T12:00") }.toMutableList()
        events[1] = events[1].copy(artist = events[1].artist.copy(hiddenFromArtistList = true))
        val catalog =
            details(
                events,
                similarities =
                    ProgramSimilarityCatalog.decode(
                        """{"festivalYear":2026,"provenance":{},"similarArtistIDsByArtistID":{"1":[1,99,2,4,3]}}"""
                    ),
            )
        assertEquals(listOf(4L, 3L), catalog.similarArtists(1, 5).map { it.artistID })
        assertSame(events[3].artist, catalog.similarArtists(1, 1).single())
        assertTrue(catalog.similarArtists(1, 0).isEmpty())
        assertTrue(catalog.similarArtists(1, -1).isEmpty())
        assertTrue(catalog.similarArtists(99, 5).isEmpty())
    }

    @Test
    fun artistConflictsExcludeTheSameArtistAndMissingDurations() {
        val concert = event(4294967297, "2026-07-04T12:00")
        val collision = event(2, "2026-07-04T12:30")
        val sameArtist = event(3, "2026-07-04T12:30", artist = concert.artist.artistID)
        val unknown = event(4, "2026-07-04T12:30", duration = null)
        val catalog = details(listOf(concert, collision, sameArtist, unknown))
        val result = catalog.conflicts(concert.artist.artistID, setOf(2, 3, 4))
        assertSame(collision, result.first().events.single())
        assertTrue(catalog.conflicts(unknown.artist.artistID, setOf(2)).single().events.isEmpty())
    }

    @Test
    fun nearbyPlacesAreSortedFilteredAndLimitedInSharedCode() {
        val places = (1..15).map { place.copy(placeKey = "n:$it") }
        val catalog =
            details(
                emptyList(),
                places,
                TransferSource { _, to ->
                    when (to) {
                        "n:15" -> null
                        "n:14" -> Transfer(1.0, 11, "knownRoute")
                        else -> Transfer(20.0 - to.substringAfter(":").toInt(), 10, "knownRoute")
                    }
                },
            )
        assertEquals((13 downTo 4).map { "n:$it" }, catalog.nearby("n:1").map { it.place.placeKey })
    }

    @Test
    fun placeDaysKeepTheFiveAmBoundaryAndHighlightedSelection() {
        val overnight = event(1, "2026-07-04T02:00")
        val start = time("2026-07-04T05:00")
        val day = ProgramDay("2026-07-04", 2026, 7, 4, start, start + 86400)
        val show = event(2, "2026-07-04T18:00").copy(assignedDay = OccurrenceDay(day))
        val catalog = details(listOf(overnight, show))
        assertEquals("2026-07-03", catalog.placeDays(place.placeKey).first().dayID)
        fun selected(id: Long?, now: Double) =
            catalog.initialPlaceDay(place.placeKey, id, listOf(day), now)
        assertEquals("2026-07-03", selected(null, start - 1))
        assertEquals(day.id, selected(2, start - 1))
        assertEquals(day.id, selected(null, start))
        assertEquals("2026-07-03", selected(null, day.end))
    }

    private val clock = time("2026-07-04T02:00")
    private val freshness = PlanFreshness(clock, "cache", clock, true, clock, true, clock)
    private val policy = PlanFreshnessPolicy()

    private fun plan(events: List<PlanEvent>) =
        PersonalPlanSnapshot(2026, events, 0, false, false, freshness, emptyList(), emptyList())

    @Test
    fun dayPlanRetainsSimultaneousEventsConflictsAndEndedTransitionSources() {
        val events =
            listOf(
                PlanEvent(1, clock - 3600, clock - 1, 3, true, 3),
                PlanEvent(2, clock - 1800, clock + 3600, 3, true, 2),
                PlanEvent(3, clock + 30, clock + 7200, 3, true, 1),
            )
        val input =
            plan(events)
                .copy(
                    transitions =
                        listOf(
                            PlanTransition(1, 3, TransitionStatus.TIGHT),
                            PlanTransition(2, 3, TransitionStatus.UNKNOWN),
                        ),
                    conflicts = listOf(PlanConflict(2, 3, 10)),
                )
        val result = PersonalPlan.day(input, clock, "Europe/Berlin", policy)
        assertEquals("plan", result.kind)
        assertEquals(3, result.day)
        assertEquals(listOf(2L, 3L), result.rows.map { it.eventID })
        assertEquals(10, result.rows.last().conflictMinutes)
        assertEquals(0, result.rows.last().incomingTransitionIndex)
        assertEquals(1, result.rows.last().friendSaveCount)
        assertNull(
            PersonalPlan.day(input, clock + 86401, "Europe/Berlin", policy)
                .rows
                .firstOrNull()
                ?.friendSaveCount
        )
    }

    @Test
    fun nextEventKeepsLatestStartedEventSemanticsAndIncompletePlanStates() {
        val events =
            listOf(
                PlanEvent(1, clock - 100, clock + 1000, 3, true, null),
                PlanEvent(2, clock - 50, clock - 1, 3, true, null),
                PlanEvent(3, clock + 50, clock + 500, 3, true, null),
            )
        val input = plan(events)
        assertEquals(3L, PersonalPlan.next(input, clock, policy).eventID)
        assertEquals(
            "planUnavailable",
            PersonalPlan.next(input.copy(hasUnplacedSavedEvents = true), clock, policy).kind,
        )
        assertEquals(
            "noSavedEvents",
            PersonalPlan.next(
                    input.copy(events = events.map { it.copy(saved = false) }),
                    clock,
                    policy,
                )
                .kind,
        )
    }

    @Test
    fun freshnessKeepsStrictAgeBoundariesAndSeparatesScheduleFromFriendState() {
        assertFalse("festivalDataTooOld" in policy.staleReasons(freshness, clock + 10800, true))
        assertTrue("festivalDataTooOld" in policy.staleReasons(freshness, clock + 10801, true))
        val unknown = freshness.copy(recommendationsAt = null, friendsAt = null)
        assertEquals(
            listOf("recommendationsAgeUnknown", "friendDataAgeUnknown"),
            policy.staleReasons(unknown, clock, false),
        )
        assertTrue(policy.staleReasons(unknown, clock, true).isEmpty())
        assertEquals(
            listOf("timestampInFuture"),
            policy.staleReasons(freshness, clock - 301, false),
        )
    }

    @Test
    fun timelineSchedulesStateChangesAndCapsEntriesWithReload() {
        val events =
            (1..8).map {
                PlanEvent(it.toLong(), clock + it * 100, clock + it * 100 + 50, 3, true, null)
            }
        val result = PersonalPlan.timeline(plan(events), clock, policy, 3)
        assertEquals(3, result.entries.size)
        assertTrue(result.reloadAtEnd)
        assertEquals("upcoming", if (result.entries.first().ongoing) "ongoing" else "upcoming")
        assertEquals(events.first().start, result.entries[1].timestamp)
        assertTrue(result.entries[1].ongoing)
    }
}
