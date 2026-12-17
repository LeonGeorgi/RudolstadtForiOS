package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.state.StateCell

data class RecommendationState(
    val phase: LoadPhase = LoadPhase.LOADING,
    val eventIDs: List<Long> = emptyList(),
    val generatedAt: Double? = null,
    val requestGeneration: Long = 0,
    /** Saved inputs belonging to this completed plan, retained until its replacement is ready. */
    val savedEventIDs: List<Long> = emptyList(),
)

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
            else RecommendationState(requestGeneration = generation)
        )
        return generation
    }

    fun complete(token: Long, ids: List<Long>, now: Double, savedEventIDs: List<Long>) {
        if (token != generation) return
        cell.set(RecommendationState(LoadPhase.READY, ids, now, generation, savedEventIDs))
    }
}
