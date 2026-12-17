package de.leongeorgi.rudolstadt.planning

import de.leongeorgi.rudolstadt.festival.*

object ProgramRecommendations {
    fun build(
        program: FestivalProgram,
        saved: List<Long>,
        ratings: Map<Long, Int>,
        now: Double,
        eligibleIDs: Set<Long>?,
        transfer: TransferSource,
        cancelled: () -> Boolean,
    ): List<Long> =
        RecommendationPlanner(program.events, saved, ratings, now, eligibleIDs, transfer, cancelled)
            .generate()
}

data class ProgramSections(
    val scheduled: List<ProgramOccurrence>,
    val unknownTime: List<ProgramOccurrence>,
    val unknownDate: List<ProgramOccurrence>,
) {
    val unplaced
        get() = (unknownTime + unknownDate).sortedWith(ProgramSchedule.order)
}

object ProgramSchedule {
    internal val order =
        compareBy<ProgramOccurrence> { it.startTimestamp == null }
            .thenBy { it.startTimestamp }
            .thenBy { it.knownDateTimestamp == null }
            .thenBy { it.knownDateTimestamp }
            .thenBy { it.eventID }

    fun day(event: ProgramOccurrence): Int = event.festivalDayNumber

    fun precedes(first: ProgramOccurrence, second: ProgramOccurrence): Boolean =
        order.compare(first, second) < 0

    fun days(events: List<ProgramOccurrence>): List<Int> =
        events.map(::day).distinct().filter { it > 0 }.sorted()

    fun unplaced(events: List<ProgramOccurrence>): List<ProgramOccurrence> =
        events.filter { it.startTimestamp == null || it.assignedDay == null }.sortedWith(order)

    fun sections(
        events: List<ProgramOccurrence>,
        dayNumber: Int?,
        dayID: String?,
    ): ProgramSections {
        fun selected(e: ProgramOccurrence) =
            if (dayNumber != null) day(e) == dayNumber else e.assignedDay?.date?.id == dayID
        return ProgramSections(
            events.filter { it.startTimestamp != null && selected(it) },
            events.filter {
                it.startTimestamp == null && it.knownDateTimestamp != null && selected(it)
            },
            events.filter {
                if (dayNumber != null) it.knownDateTimestamp == null else it.assignedDay == null
            },
        )
    }
}

data class PlanOverlap(val firstEventID: Long, val secondEventID: Long, val overlapMinutes: Int)

data class PlanFacts(val transitions: List<TransitionAssessment>, val overlaps: List<PlanOverlap>)

/** Plan facts serve native watch transport and Android without depending on either UI toolkit. */
object PlanFactsCalculator {
    fun calculate(
        events: List<ProgramOccurrence>,
        defaultMinutes: Int,
        transfer: TransferSource,
    ): PlanFacts {
        fun duration(event: ProgramOccurrence) = event.planningMinutes(defaultMinutes)
        fun assess(a: ProgramOccurrence, b: ProgramOccurrence) =
            ProgramTransitions.assess(
                a,
                duration(a),
                b,
                duration(b),
                TransitionPolicy.savedEventWarning,
                transfer,
            )
        val transitions = mutableListOf<TransitionAssessment>()
        val overlaps = mutableListOf<PlanOverlap>()
        val order =
            compareBy<TransitionAssessment> { it.status.priority }
                .thenByDescending { it.projectedLatenessMinutes ?: -1 }
                .thenByDescending { it.transfer?.walkingMinutes ?: -1 }
                .thenBy { it.firstEventID }
        for ((_, dayEvents) in
            events.groupBy { it.festivalDayNumber }.toList().sortedBy { it.first }) {
            val sorted = dayEvents.sortedWith(ProgramSchedule.order)
            val groups = mutableListOf<MutableList<ProgramOccurrence>>()
            var groupEnd: Double? = null
            for (event in sorted) {
                val start = event.startTimestamp ?: continue
                val end = start + duration(event) * 60
                if (groupEnd != null && start < groupEnd) {
                    groups.last().add(event)
                    groupEnd = maxOf(groupEnd, end)
                } else {
                    groups.add(mutableListOf(event))
                    groupEnd = end
                }
            }
            groups.zipWithNext().forEach { (previous, next) ->
                next.forEach { event ->
                    previous.map { assess(it, event) }.minWithOrNull(order)?.let(transitions::add)
                }
            }
            for (first in sorted.indices) for (second in first + 1 until sorted.size) {
                val assessment = assess(sorted[first], sorted[second])
                if (assessment.timeOverlapMinutes > 0)
                    overlaps.add(
                        PlanOverlap(
                            assessment.firstEventID,
                            assessment.secondEventID,
                            assessment.timeOverlapMinutes,
                        )
                    )
            }
        }
        return PlanFacts(transitions, overlaps)
    }
}
