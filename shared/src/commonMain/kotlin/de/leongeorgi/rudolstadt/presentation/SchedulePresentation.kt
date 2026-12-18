package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import de.leongeorgi.rudolstadt.profile.ProfileState

data class ScheduleState(
    val phase: LoadPhase,
    val events: List<ProgramOccurrence>,
)

enum class ScheduleFilter(val key: String, val storedCode: Int) {
    ALL("all", 0),
    INTERESTING("interesting", 1),
    OPTIMAL("optimal", 2),
    SAVED("saved", 3);

    companion object {
        fun stored(code: Int) = entries.firstOrNull { it.storedCode == code } ?: ALL
    }

    fun shown(
        events: List<ProgramOccurrence>,
        profile: ProfileState,
        recommendation: RecommendationState,
    ): ScheduleState {
        val visible = when (this) {
            SAVED -> events.filter { it.eventID in profile.saved }
            INTERESTING -> events.filter {
                it.eventID in profile.saved || it.artist.artistID in profile.positiveArtistIDs
            }
            OPTIMAL -> {
                if (recommendation.phase != LoadPhase.READY)
                    return ScheduleState(recommendation.phase, emptyList())
                val plan = (recommendation.eventIDs + recommendation.savedEventIDs).toSet()
                events.filter { it.eventID in profile.saved || it.eventID in plan }
            }
            ALL -> events
        }
        return ScheduleState(LoadPhase.READY, visible)
    }
}
