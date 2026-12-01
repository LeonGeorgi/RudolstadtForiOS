package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.news.*
import de.leongeorgi.rudolstadt.planning.EventMinutes
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlin.test.*

class PresentationTests {
    private val failure = AppFailure("apiNotResponding", "connection")

    @Test
    fun staleRecommendationCannotPublishDuringTheNextInputsDebounce() {
        val vm = RecommendationViewModel()
        val old = vm.beginRefresh()
        vm.inputsChanged()
        vm.update(old, listOf(1), emptyList(), 100.0)
        assertEquals(LoadPhase.LOADING, vm.current.phase)
        val current = vm.beginRefresh()
        vm.update(current, listOf(2), listOf(EventMinutes(2, 45)), 101.0)
        assertEquals(listOf(2L), vm.current.eventIDs)
        vm.beginRefresh()
        assertEquals(listOf(EventMinutes(2, 45)), vm.current.durations)
        vm.disable()
        vm.update(current, listOf(1), emptyList(), 102.0)
        assertTrue(vm.current.eventIDs.isEmpty())
    }

    @Test
    fun recommendationRefreshKeepsTheLastCompletePlanUntilItsReplacementIsReady() {
        val vm = RecommendationViewModel()
        val first = vm.beginRefresh()
        val durations = listOf(EventMinutes(42, 60))
        vm.update(first, listOf(42), durations, 100.0, savedEventIDs = listOf(7))
        val observed = mutableListOf<RecommendationState>()
        val observation = vm.observe { observed.add(it) }

        val refresh = vm.beginRefresh()
        assertEquals(LoadPhase.READY, vm.current.phase)
        assertEquals(listOf(42L), vm.current.eventIDs)
        assertEquals(durations, vm.current.durations)
        assertEquals(100.0, vm.current.generatedAt)
        assertEquals(listOf(7L), vm.current.savedEventIDs)

        vm.inputsChanged()
        vm.update(refresh, listOf(99), emptyList(), 101.0)
        assertEquals(listOf(42L), vm.current.eventIDs)
        assertEquals(listOf(7L), vm.current.savedEventIDs)
        val replacement = vm.beginRefresh()
        vm.update(replacement, listOf(43), emptyList(), 102.0)
        assertEquals(listOf(43L), vm.current.eventIDs)
        assertTrue(observed.all { it.phase == LoadPhase.READY })

        vm.reset()
        vm.update(replacement, listOf(42), durations, 103.0)
        assertEquals(LoadPhase.LOADING, vm.current.phase)
        assertTrue(vm.current.eventIDs.isEmpty())
        assertNull(vm.current.durations)
        assertTrue(vm.current.savedEventIDs.isEmpty())
        observation.cancel()
    }

    @Test
    fun anEmptyCompletedRecommendationStaysReadyDuringRefresh() {
        val vm = RecommendationViewModel()
        vm.update(vm.beginRefresh(), emptyList(), emptyList(), 100.0)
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
        vm.update(request, listOf(42), listOf(EventMinutes(42, 60)), 100.0)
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
        vm.selectType("stage")
        vm.selectGenre("folk")
        vm.selectGroups(mapOf("region" to "europe"))
        assertTrue(vm.current.hasActiveFilters)
        vm.availableGenres(emptySet())
        assertNull(vm.current.browseGenre)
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

    private fun profile(readOnly: Boolean = false) = ProfileViewModel(true, true, true, readOnly)

    @Test
    fun profileMutationsOwnValuesVersionsAndPendingUploads() {
        val vm = profile()
        assertTrue(vm.mutate(ProfileMutation.ToggleSavedEvent(42), true, 100.0, "first"))
        assertTrue(vm.isSaved(42))
        assertTrue(vm.consumeRecommendationChange())
        assertFalse(vm.consumeRecommendationChange())
        assertEquals(setOf("event:42"), vm.current.pending)
        vm.mutate(ProfileMutation.ToggleSavedEvent(42), true, 99.0, "second")
        assertEquals(100.001, vm.current.changes.single().version.modifiedAt, .000001)
        assertFalse(vm.isSaved(42))
    }

    @Test
    fun profilePermissionsAndMissingMetadataCannotEraseUserValues() {
        val vm = profile()
        vm.mutate(ProfileMutation.SetArtistRating(7, rating = 3), true, 100.0, "rating")
        vm.mutate(ProfileMutation.SetArtistRating(8, rating = -1), true, 100.0, "negative")
        assertEquals(setOf(7L), vm.current.positiveArtistIDs)
        assertFalse(
            vm.mutate(ProfileMutation.SetArtistRating(7, rating = 0), false, 101.0, "bad")
        )
        assertEquals(3, vm.rating(7))
        assertFalse(
            profile(true).mutate(ProfileMutation.ToggleSavedEvent(42), true, 100.0, "readonly")
        )
        val limited = ProfileViewModel(true, true, false, false)
        assertFalse(
            limited.mutate(ProfileMutation.SetArtistNote(7, text = "note"), true, 100.0, "note")
        )
    }

    @Test
    fun syncErrorsRemainVisibleUntilConfirmedSuccess() {
        val vm = SyncViewModel()
        vm.sync(SyncPhase.ERROR, "Offline", false)
        vm.sync(SyncPhase.IDLE, null, false)
        assertEquals(SyncPhase.ERROR, vm.current.phase)
        assertTrue(vm.current.shouldWarn)
        vm.confirmSuccess()
        assertFalse(vm.current.shouldWarn)
        vm.sync(SyncPhase.IDLE, null, true)
        assertEquals(SyncPhase.SYNCING, vm.current.phase)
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
    fun articleReadStateSupportsTextIDsAndIsIsolatedByFestival() {
        val history = NewsHistoryViewModel()
        history.restoreFestivalHistory("festival/a", setOf("existing"))
        history.restoreFestivalHistory("festival/a", emptySet())
        assertTrue(history.isArticleRead("existing", "festival/a", false))
        assertEquals(
            NewsReadEffect.STORE_FESTIVAL,
            history.markArticleRead("opening", "festival/a", false),
        )
        assertFalse(history.isArticleRead("opening", "festival/b", false))
        assertEquals(NewsReadEffect.NONE, history.markArticleRead("opening", "festival/a", false))
        assertEquals(NewsReadEffect.STORE_LEGACY, history.markArticleRead("42", "current", true))
        assertEquals(listOf(42L), history.current.read)
        assertFalse(history.isArticleRead("42", "festival/a", false))
        assertEquals(
            NewsReadEffect.STORE_FESTIVAL,
            history.markArticleRead("text-id", "current", true),
        )
    }

    @Test
    fun newsRefreshDeduplicationThrottleAndDeletionAreShared() {
        val vm = NewsServiceViewModel()
        assertEquals(NewsRefreshAction.FETCH, vm.begin(true, 100.0, false))
        assertEquals(NewsRefreshAction.REUSE, vm.begin(false, 101.0, false))
        assertTrue(vm.foregroundRequested)
        vm.downloaded(listOf(message(1), message(1)), false)
        vm.finished()
        assertEquals(1, vm.current.items.size)
        assertEquals("news.storage.failed", vm.current.notice)
        assertEquals(NewsRefreshAction.AVAILABLE, vm.begin(false, 200.0, false))
        assertTrue(vm.beginDelete())
        assertFalse(vm.beginDelete())
        vm.endDelete(true)
        assertEquals(NewsRefreshAction.FETCH, vm.begin(false, 201.0, false))
    }

    @Test
    fun newsRejectsWrongFestivalAndRetainsAnExistingSnapshotAfterFailure() {
        val vm = NewsViewModel("festival", "2026")
        val snapshot = NewsSnapshot("festival", "2026", emptyList(), 1)
        assertFails { vm.apply(snapshot.copy(festivalID = "other"), emptyList(), "cache", null) }
        vm.apply(snapshot, listOf(message(1)), "cache", null)
        val request = vm.beginRefresh()
        assertEquals(NewsEffect.NONE, vm.refreshFailed(request.generation).effect)
        assertSame(snapshot, vm.current.snapshot)
        assertEquals("news.refresh.failed", vm.current.notice)
        assertEquals("item", vm.notificationDestination(1, false))
    }
}
