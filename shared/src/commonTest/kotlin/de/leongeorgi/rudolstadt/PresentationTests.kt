package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.news.*
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlin.test.*

class PresentationTests {
    @Test
    fun staleRecommendationCannotPublishDuringTheNextInputsDebounce() {
        val vm = RecommendationViewModel()
        val old = vm.beginRefresh()
        vm.inputsChanged()
        vm.complete(old, listOf(1), 100.0, emptyList())
        assertEquals(LoadPhase.LOADING, vm.current.phase)
        val current = vm.beginRefresh()
        vm.complete(current, listOf(2), 101.0, emptyList())
        assertEquals(listOf(2L), vm.current.eventIDs)
        vm.beginRefresh()
        assertEquals(101.0, vm.current.generatedAt)
        vm.disable()
        vm.complete(current, listOf(1), 102.0, emptyList())
        assertTrue(vm.current.eventIDs.isEmpty())
    }

    @Test
    fun recommendationRefreshKeepsTheLastCompletePlanUntilItsReplacementIsReady() {
        val vm = RecommendationViewModel()
        val first = vm.beginRefresh()
        vm.complete(first, listOf(42), 100.0, savedEventIDs = listOf(7))
        val observed = mutableListOf<RecommendationState>()
        val observation = vm.observe { observed.add(it) }

        val refresh = vm.beginRefresh()
        assertEquals(LoadPhase.READY, vm.current.phase)
        assertEquals(listOf(42L), vm.current.eventIDs)
        assertEquals(100.0, vm.current.generatedAt)
        assertEquals(listOf(7L), vm.current.savedEventIDs)

        vm.inputsChanged()
        vm.complete(refresh, listOf(99), 101.0, emptyList())
        assertEquals(listOf(42L), vm.current.eventIDs)
        assertEquals(listOf(7L), vm.current.savedEventIDs)
        val replacement = vm.beginRefresh()
        vm.complete(replacement, listOf(43), 102.0, emptyList())
        assertEquals(listOf(43L), vm.current.eventIDs)
        assertTrue(observed.all { it.phase == LoadPhase.READY })

        vm.reset()
        vm.complete(replacement, listOf(42), 103.0, emptyList())
        assertEquals(LoadPhase.LOADING, vm.current.phase)
        assertTrue(vm.current.eventIDs.isEmpty())
        assertNull(vm.current.generatedAt)
        assertTrue(vm.current.savedEventIDs.isEmpty())
        observation.cancel()
    }

    @Test
    fun anEmptyCompletedRecommendationStaysReadyDuringRefresh() {
        val vm = RecommendationViewModel()
        vm.complete(vm.beginRefresh(), emptyList(), 100.0, emptyList())
        vm.beginRefresh()
        assertEquals(LoadPhase.READY, vm.current.phase)
        assertTrue(vm.current.eventIDs.isEmpty())
        assertEquals(100.0, vm.current.generatedAt)
    }

    @Test
    fun eachRecommendationRequestPublishesLoadingAndThenOneCompleteResult() {
        val vm = RecommendationViewModel()
        val phases = mutableListOf<LoadPhase>()
        val observation = vm.observe { phases.add(it.phase) }
        val request = vm.beginRefresh()
        vm.complete(request, listOf(42), 100.0, emptyList())
        assertEquals(listOf(LoadPhase.LOADING, LoadPhase.READY), phases)
        assertEquals(listOf(42L), vm.current.eventIDs)
        observation.cancel()
        observation.cancel()
    }

    @Test
    fun discoveryClearsFiltersWithoutLosingSearchOrFavorites() {
        val vm = DiscoveryViewModel()
        vm.search("Folk")
        vm.favoritesOnly(true)
        vm.selectGroups(mapOf("genre" to "folk", "region" to "europe"))
        assertTrue(vm.current.hasActiveFilters)
        vm.clearFilters()
        assertFalse(vm.current.hasActiveFilters)
        assertEquals("Folk", vm.current.search)
        assertTrue(vm.current.favoritesOnly)
    }

    @Test
    fun festivalEditionOptionsScopeYearsAndPreserveAnAvailableYearOnSwitch() {
        val rudolstadtCurrent = FestivalIdentity("rudolstadt", "2026")
        val rudolstadtArchive = FestivalIdentity("rudolstadt", "2024")
        val ludwigsburg = FestivalIdentity("ludwigsburg", "2026")
        val options =
            FestivalEditionOptions(listOf(rudolstadtCurrent, rudolstadtArchive, ludwigsburg))

        assertEquals(listOf(rudolstadtCurrent, ludwigsburg), options.festivals)
        assertEquals(listOf(rudolstadtCurrent, rudolstadtArchive), options.editions("rudolstadt"))
        assertEquals(listOf(ludwigsburg), options.editions("ludwigsburg"))
        assertEquals(rudolstadtArchive, options.selectingFestival("rudolstadt", "2024"))
        assertEquals(ludwigsburg, options.selectingFestival("ludwigsburg", "2024"))
        assertNull(options.selectingFestival("unregistered", "2026"))
    }

    @Test
    fun profileMutationsOwnValuesVersionsAndPendingUploads() {
        val policy = UserDataPolicy()
        val toggle = ProfileMutation.ToggleSavedEvent(42)
        val first = ProfileState().applyingLocalChange(toggle, policy, true, 100.0, "first")
        assertTrue(42L in first.saved)
        assertEquals(setOf("event:42"), first.pending)
        val second = first.applyingLocalChange(toggle, policy, true, 99.0, "second")
        assertEquals(100.001, second.changes.single().version.modifiedAt, .000001)
        assertFalse(42L in second.saved)
        assertTrue(42L in first.saved)
    }

    @Test
    fun profilePermissionsAndMissingMetadataCannotEraseUserValues() {
        val policy = UserDataPolicy(artistNotes = UserDataAccess.READ_ONLY)
        fun ProfileState.apply(mutation: ProfileMutation, available: Boolean = true) =
            applyingLocalChange(mutation, policy, available, 100.0, "test")

        val state = ProfileState()
            .apply(ProfileMutation.SetArtistRating(7, rating = 3))
            .apply(ProfileMutation.SetArtistRating(8, rating = -1))
        assertEquals(setOf(7L), state.positiveArtistIDs)
        assertSame(state, state.apply(ProfileMutation.SetArtistRating(7, rating = 0), false))
        assertSame(state, state.apply(ProfileMutation.SetArtistRating(7, rating = 3)))
        assertEquals(3, state.ratings[7L])
        assertSame(state, state.apply(ProfileMutation.SetArtistNote(7, text = "note")))
        val readOnly = UserDataPolicy(UserDataAccess.READ_ONLY, UserDataAccess.READ_ONLY, UserDataAccess.UNSUPPORTED)
        assertSame(state, state.applyingLocalChange(ProfileMutation.ToggleSavedEvent(42), readOnly, true, 100.0, "readonly"))
        assertFalse(ProfileMutation.UpdateBadge("Test", 0.5).permitted(readOnly, true))
    }

    @Test
    fun friendRatingsKeepTheFirstBadgeWhenAnArtistOccursTwice() {
        val badge = ArtistPreference(7, 0, "star")
        val friend = SharedProfile("a", "A", null, null, 30.0, 2026, emptyList(), listOf(badge))
        assertNull(friend.ratingFor(7))
        assertNull(friend.copy(preferences = listOf(badge, ArtistPreference(8, 2))).ratingFor(7))
        val duplicate = friend.copy(preferences = listOf(badge, ArtistPreference(7, 2)))
        assertSame(badge, duplicate.ratingFor(7))
    }

    private fun message(id: Long, language: String = "de") =
        NewsMessage(id, language, "", "", "Title", "", "")

    @Test
    fun historyAndForegroundUpdatesPreventNotificationReplays() {
        val history = NewsHistoryViewModel()
        assertTrue(history.initialize(listOf(message(1))))
        assertFalse(history.notificationEligible(message(1), "de", false))
        assertTrue(history.notificationEligible(message(2), "de", false))
        history.markRead(listOf(2))
        assertFalse(history.notificationEligible(message(2), "de", false))
        assertFalse(history.notificationEligible(message(3, "en"), "de", false))
        assertFalse(history.notificationEligible(message(3), "de", true))
        history.toggleRead(2)
        assertTrue(history.notificationEligible(message(2), "de", false))
    }

    @Test
    fun newsRefreshDeduplicationThrottleAndDeletionAreShared() {
        val vm = NewsViewModel()
        assertEquals(NewsRefreshAction.FETCH, vm.begin(true, 100.0, false))
        assertEquals(NewsRefreshAction.REUSE, vm.begin(false, 101.0, false))
        assertTrue(vm.foregroundRequested)
        vm.downloaded(listOf(message(1), message(1)), false)
        vm.finished()
        assertEquals(1, vm.current.items.size)
        assertEquals(NewsNotice.STORAGE_FAILED, vm.current.notice)
        assertEquals(NewsRefreshAction.AVAILABLE, vm.begin(false, 200.0, false))
        assertTrue(vm.beginDelete())
        assertFalse(vm.beginDelete())
        vm.endDelete(true)
        assertEquals(NewsRefreshAction.FETCH, vm.begin(false, 201.0, false))
    }
}
