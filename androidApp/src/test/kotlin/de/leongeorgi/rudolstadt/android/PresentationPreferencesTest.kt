package de.leongeorgi.rudolstadt.android

import de.leongeorgi.rudolstadt.android.data.LocalSettings
import de.leongeorgi.rudolstadt.android.data.SettingsSerializer
import de.leongeorgi.rudolstadt.presentation.ScheduleFilter
import de.leongeorgi.rudolstadt.profile.PersonalProfile
import de.leongeorgi.rudolstadt.profile.ProfileState
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Test

class PresentationPreferencesTest {
    @Test
    fun artistFiltersKeepFavoritesWhenTheEditionChangesAndClearBothOnReset() {
        val filters = ArtistFilters()
        filters.favoritesOnly = true
        filters.groups = mapOf("genre" to "folk")
        filters.clear(keepFavorites = true)
        assertTrue(filters.groups.isEmpty())
        assertTrue(filters.active)
        assertTrue(filters.favoritesOnly)
        filters.groups = mapOf("kind" to "band")
        filters.clear()
        assertTrue(filters.groups.isEmpty())
        assertFalse(filters.active)
    }

    @Test
    fun controllerSnapshotsOverrideLegacyProfilesForCurrentAndArchivedEditions() {
        val selections = ProfileState(PersonalProfile(savedEventIDs = listOf(42)))
        for (edition in listOf("rudolstadt/2026", "rudolstadt/2025")) {
            val settings =
                LocalSettings(
                    edition = edition,
                    profiles = mapOf(edition to PersonalProfile(savedEventIDs = listOf(1))),
                )
            val state = AppState(settings = settings, syncedProfiles = mapOf(edition to selections))
            assertSame(selections, state.profile)
            assertEquals(listOf(42L), state.profile.profile.savedEventIDs)
            assertEquals(listOf(1L), settings.profile().savedEventIDs)
        }
    }

    @Test
    fun existingSettingsRemainReadableAfterAddingGridDensityAndEditionFilters() = runBlocking {
        val old =
            """{"edition":"rudolstadt/2025","artistLayout":"grid","theme":"dark","profiles":{},"readNews":[42]}"""
        val settings = SettingsSerializer.readFrom(ByteArrayInputStream(old.toByteArray()))
        assertEquals("rudolstadt/2025", settings.edition)
        assertEquals("grid", settings.artistLayout)
        assertEquals("comfortable", settings.artistGridDensity)
        assertEquals("dark", settings.theme)
        assertFalse(settings.alwaysShowEventDetails)
        assertEquals(setOf(42L), settings.readNews)
        assertEquals(ScheduleFilter.ALL, settings.scheduleFilterFor(settings.edition, true))
    }

    @Test
    fun alwaysShowConcertDetailsSurvivesRelaunchAndFestivalChanges() = runBlocking {
        val settings = LocalSettings(alwaysShowEventDetails = true, edition = "ludwigsburg/2026")
        val output = ByteArrayOutputStream()
        SettingsSerializer.writeTo(settings, output)
        val restored = SettingsSerializer.readFrom(ByteArrayInputStream(output.toByteArray()))
        assertTrue(restored.alwaysShowEventDetails)
        assertTrue(restored.copy(edition = "rudolstadt/2025").alwaysShowEventDetails)
        assertFalse(restored.copy(alwaysShowEventDetails = false).alwaysShowEventDetails)
    }

    @Test
    fun filtersSurviveRelaunchIndependentlyForEachFestivalEdition() = runBlocking {
        val settings =
            LocalSettings(
                artistLayout = "grid",
                artistGridDensity = "compact",
                scheduleFilters =
                    mapOf(
                        "rudolstadt/2026" to "saved",
                        "rudolstadt/2025" to "interesting",
                        "ludwigsburg/2026" to "optimal",
                    ),
            )
        val output = ByteArrayOutputStream()
        SettingsSerializer.writeTo(settings, output)
        val restored = SettingsSerializer.readFrom(ByteArrayInputStream(output.toByteArray()))
        assertEquals(settings, restored)
        assertEquals(ScheduleFilter.SAVED, restored.scheduleFilterFor("rudolstadt/2026", true))
        assertEquals(ScheduleFilter.INTERESTING, restored.scheduleFilterFor("rudolstadt/2025", true))
        assertEquals(ScheduleFilter.OPTIMAL, restored.scheduleFilterFor("ludwigsburg/2026", true))
        assertEquals(ScheduleFilter.ALL, restored.scheduleFilterFor("ludwigsburg/2026", false))
        assertEquals(ScheduleFilter.ALL, restored.scheduleFilterFor("rudolstadt/2024", true))
    }

    @Test
    fun unrecognizedFiltersFallBackToAnAvailableView() {
        val settings = LocalSettings(scheduleFilters = mapOf("future" to "unsupported"))
        assertEquals(ScheduleFilter.ALL, settings.scheduleFilterFor("future", true))
    }

    @Test
    fun normalHourConcertShowsItsTimeWithoutRequiringZoom() {
        val layout = TimelineCellLayout(DEFAULT_TIMELINE_COLUMN_WIDTH, 60 * 1.2f)
        assertTrue(layout.showTime)
        assertTrue(layout.titleLines >= 1)
        assertFalse(layout.showSummary)
        assertTrue(TimelineCellLayout(192f, 240f).showSummary)
    }

    @Test
    fun locationFromEarlierInTheDayIsNeverPresentedAsCurrent() {
        val second = 1_000_000_000L
        assertTrue(isRecentLocation(600 * second, 610 * second, 15_000))
        assertFalse(isRecentLocation(600 * second, 630 * second, 15_000))
        assertFalse(isRecentLocation(600 * second, 900 * second))
        assertFalse(isRecentLocation(0, 10 * second))
        assertFalse(isRecentLocation(610 * second, 600 * second))
    }
}
