package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import de.leongeorgi.rudolstadt.profile.ProfileState

data class ScheduleState(
    val phase: LoadPhase,
    val events: List<ProgramOccurrence>,
)

/** A derived UI state; both native screens read the same filter and loading decisions. */
object SchedulePresentation {
    fun shown(
        events: List<ProgramOccurrence>,
        filter: String,
        profile: ProfileState,
        recommendation: RecommendationState,
    ): ScheduleState {
        val visible = when (filter) {
            "saved" -> events.filter { it.eventID in profile.saved }
            "interesting" -> events.filter {
                it.eventID in profile.saved || it.artist.artistID in profile.positiveArtistIDs
            }
            "optimal" -> {
                if (recommendation.phase != LoadPhase.READY)
                    return ScheduleState(recommendation.phase, emptyList())
                val plan = (recommendation.eventIDs + recommendation.savedEventIDs).toSet()
                events.filter { it.eventID in profile.saved || it.eventID in plan }
            }
            else -> events
        }
        return ScheduleState(LoadPhase.READY, visible)
    }
}
