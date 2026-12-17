package de.leongeorgi.rudolstadt.planning

import de.leongeorgi.rudolstadt.festival.DurationResolver
import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import kotlin.math.*
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class TransitionPolicy(
    val arrivalBufferMinutes: Int,
    val maximumMissedMinutes: Int,
    val tightTransitionThresholdMinutes: Int,
    val estimatedTransfersCanBlock: Boolean,
) {
    companion object {
        val recommendation = TransitionPolicy(2, 0, 5, false)
        val savedEventWarning = TransitionPolicy(0, 5, 5, true)
    }
}

@Serializable
enum class TransitionStatus(val priority: Int) {
    @SerialName("notApplicable") NOT_APPLICABLE(4),
    @SerialName("comfortable") COMFORTABLE(3),
    @SerialName("tight") TIGHT(1),
    @SerialName("impossible") IMPOSSIBLE(0),
    @SerialName("unknown") UNKNOWN(2),
}

@Serializable
data class TransitionAssessment(
    val firstEventID: Long,
    val secondEventID: Long,
    val timeOverlapMinutes: Int,
    val availableTransferMinutes: Int? = null,
    val transfer: Transfer? = null,
    val projectedLatenessMinutes: Int? = null,
    val status: TransitionStatus,
) {
    val isConflict
        get() = status == TransitionStatus.IMPOSSIBLE
}

object ProgramTransitions {
    fun assess(
        first: ProgramOccurrence,
        firstDuration: Int,
        second: ProgramOccurrence,
        secondDuration: Int,
        policy: TransitionPolicy,
        transfer: TransferSource,
    ): TransitionAssessment {
        val firstBefore =
            compareValues(first.startTimestamp, second.startTimestamp).takeIf { it != 0 }
                ?: compareValues(
                        first.startTimestamp?.plus(maxOf(0, firstDuration) * 60),
                        second.startTimestamp?.plus(maxOf(0, secondDuration) * 60),
                    )
                    .takeIf { it != 0 }
                ?: first.eventID.compareTo(second.eventID)
        val a = if (firstBefore <= 0) first else second
        val b = if (firstBefore <= 0) second else first
        val da = maxOf(0, if (firstBefore <= 0) firstDuration else secondDuration)
        val db = maxOf(0, if (firstBefore <= 0) secondDuration else firstDuration)
        if (a.startTimestamp == null || b.startTimestamp == null)
            return TransitionAssessment(
                first.eventID,
                second.eventID,
                0,
                status = TransitionStatus.UNKNOWN,
            )
        fun day(event: ProgramOccurrence) =
            event.assignedDay?.date?.id ?: event.festivalDayNumber.toString()
        if (day(a) != day(b))
            return TransitionAssessment(
                a.eventID,
                b.eventID,
                0,
                status = TransitionStatus.NOT_APPLICABLE,
            )
        val aEnd = a.startTimestamp + da * 60
        val bEnd = b.startTimestamp + db * 60
        val overlap =
            ceil(maxOf(0.0, minOf(aEnd, bEnd) - maxOf(a.startTimestamp, b.startTimestamp)) / 60)
                .toInt()
        val available =
            floor((b.startTimestamp - aEnd) / 60 - maxOf(0, policy.arrivalBufferMinutes)).toInt()
        val route = transfer.transfer(a.stage.placeKey, b.stage.placeKey)
        val lateness = route?.let { maxOf(0, it.walkingMinutes - available) }
        val missed = maxOf(0, policy.maximumMissedMinutes)
        val status =
            when {
                overlap > missed -> TransitionStatus.IMPOSSIBLE
                route == null || lateness == null -> TransitionStatus.UNKNOWN
                lateness > missed ->
                    if (route.isEstimated && !policy.estimatedTransfersCanBlock)
                        TransitionStatus.UNKNOWN
                    else TransitionStatus.IMPOSSIBLE
                available - route.walkingMinutes <=
                    maxOf(0, policy.tightTransitionThresholdMinutes) -> TransitionStatus.TIGHT
                else -> TransitionStatus.COMFORTABLE
            }
        return TransitionAssessment(
            a.eventID,
            b.eventID,
            overlap,
            available,
            route,
            lateness,
            status,
        )
    }
}

internal class RecommendationPlanner(
    private val input: List<ProgramOccurrence>,
    private val savedEventIDs: List<Long>,
    private val ratings: Map<Long, Int>,
    private val now: Double,
    private val eligibleIDs: Set<Long>? = null,
    private val transfer: TransferSource = TransferSource { _, _ -> null },
    private val cancelled: () -> Boolean = { false },
) {
    // Many pairs of concerts share a route. Cache missing routes as well as known ones.
    private val routes = mutableMapOf<Pair<String, String>, Transfer?>()
    private val walking = TransferSource { from, to ->
        val key = Pair(from, to)
        if (key !in routes) routes[key] = transfer.transfer(from, to)
        routes[key]
    }

    /** Integer units of 1/120 point: rating² × sqrt(duration / 60). */
    private fun score(event: ProgramOccurrence): Int {
        val rating = (ratings[event.artist.artistID] ?: 0).coerceIn(0, 3)
        val duration = maxOf(1, event.eventDuration?.minutes ?: 60)
        return round(120 * rating * rating * sqrt(duration / 60.0)).toInt()
    }

    fun generate(): List<Long> {
        if (cancelled()) return emptyList()
        val estimates = if (eligibleIDs == null) DurationResolver.resolve(input) else emptyMap()
        val events =
            input
                .filter { eligibleIDs?.contains(it.eventID) ?: it.eligibleForPlanning }
                .map { event ->
                    val estimate = estimates[event.eventID]
                    if (event.eventDuration == null && estimate != null)
                        event.copy(eventDuration = estimate)
                    else event
                }
        val savedIDs = savedEventIDs.toSet()
        val order =
            compareBy<ProgramOccurrence> { it.festivalDayNumber }
                .thenBy { it.startMinute }
                .thenBy { it.eventID }
        val saved = events.filter { it.eventID in savedIDs }.sortedWith(order)
        val savedArtists = saved.map { it.artist.artistID }.toSet()
        // Retain source order for deterministic ties, matching the Python experiment.
        val interesting = events.filter {
            if (cancelled()) return emptyList()
            (ratings[it.artist.artistID] ?: 0) > 0 &&
                it.eventID !in savedIDs &&
                it.artist.artistID !in savedArtists &&
                saved.none { other -> intersects(other, it) } &&
                it.startTimestamp != null &&
                it.startTimestamp >= now
        }
        val adjacent = Array(interesting.size) { mutableSetOf<Int>() }
        val indexOrder = Comparator<Int> { a, b -> order.compare(interesting[a], interesting[b]) }
        for (i in interesting.indices) {
            if (cancelled()) return emptyList()
            for (j in 0 until i) {
                if (
                    interesting[i].artist.artistID == interesting[j].artist.artistID ||
                        intersects(interesting[i], interesting[j])
                ) {
                    adjacent[i].add(j)
                    adjacent[j].add(i)
                }
            }
        }
        val groups = interesting.indices.groupBy { interesting[it].artist.artistID }
        val initial = mutableSetOf<Int>()
        // Same artist-first greedy seed as before; all later gains use the new objective.
        groups.keys
            .sortedWith(compareByDescending<Long> { ratings[it] ?: 0 }.thenBy { it })
            .forEach { artist ->
                if (cancelled()) return emptyList()
                groups[artist]
                    .orEmpty()
                    .sortedWith(indexOrder)
                    .firstOrNull { adjacent[it].none { neighbor -> neighbor in initial } }
                    ?.let { initial.add(it) }
            }
        val selection =
            independentSet(
                Array(adjacent.size) { adjacent[it] },
                IntArray(interesting.size) { score(interesting[it]) },
                initial,
                cancelled,
            ) ?: return emptyList()
        if (cancelled()) return emptyList()
        return selection.indices.map { interesting[it] }.sortedWith(order).map { it.eventID }
    }

    private fun intersects(a: ProgramOccurrence, b: ProgramOccurrence): Boolean {
        val assessment =
            ProgramTransitions.assess(
                a,
                a.eventDuration?.minutes ?: 60,
                b,
                b.eventDuration?.minutes ?: 60,
                TransitionPolicy.recommendation,
                walking,
            )
        return assessment.isConflict ||
            (eligibleIDs != null && assessment.status == TransitionStatus.UNKNOWN)
    }
}
