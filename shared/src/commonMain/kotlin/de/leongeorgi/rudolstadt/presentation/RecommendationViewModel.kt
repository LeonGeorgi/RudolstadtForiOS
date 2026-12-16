package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.planning.EventMinutes
import de.leongeorgi.rudolstadt.state.StateCell

data class RecommendationState(
    val phase: LoadPhase = LoadPhase.LOADING,
    val eventIDs: List<Long> = emptyList(),
    val durations: List<EventMinutes>? = null,
    val generatedAt: Double? = null,
    val requestGeneration: Long = 0,
    /** Saved inputs belonging to this completed plan, retained until its replacement is ready. */
    val savedEventIDs: List<Long> = emptyList(),
)

enum class PlanningAvailability {
    AVAILABLE,
    UNSUPPORTED,
    UNAVAILABLE,
}

class RecommendationViewModel {
    private val cell = StateCell(RecommendationState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (RecommendationState) -> Unit) = cell.observe(observer)

    private var generation = 0L

    fun reset() {
        generation++
        cell.set(RecommendationState(requestGeneration = generation))
    }

    fun unavailable() {
        generation++
        cell.set(RecommendationState(LoadPhase.FAILED, requestGeneration = generation))
    }

    fun disable() {
        generation++
        cell.set(RecommendationState(LoadPhase.READY, requestGeneration = generation))
    }

    /** A newer input invalidates an in-flight result immediately, even during debounce. */
    fun inputsChanged(): Long = ++generation

    fun beginRefresh(): Long {
        generation++
        // A usable plan stays visible while its replacement is calculated.
        cell.set(
            if (current.phase == LoadPhase.READY) current.copy(requestGeneration = generation)
            else RecommendationState(durations = current.durations, requestGeneration = generation)
        )
        return generation
    }

    fun update(
        token: Long,
        ids: List<Long>,
        durations: List<EventMinutes>,
        now: Double,
        savedEventIDs: List<Long> = emptyList(),
    ) {
        if (token == generation)
            cell.set(
                RecommendationState(LoadPhase.READY, ids, durations, now, generation, savedEventIDs)
            )
    }

    fun complete(
        token: Long,
        result: de.leongeorgi.rudolstadt.planning.RecommendationResult,
        now: Double,
        savedEventIDs: List<Long> = emptyList(),
    ) {
        update(token, result.eventIDs, result.durations, now, savedEventIDs)
    }

    fun beginCalculation(hasProgram: Boolean, planning: PlanningAvailability): Long? =
        when {
            !hasProgram -> {
                reset()
                null
            }
            planning == PlanningAvailability.UNSUPPORTED -> {
                disable()
                null
            }
            planning == PlanningAvailability.UNAVAILABLE -> {
                unavailable()
                null
            }
            else -> beginRefresh()
        }
}
