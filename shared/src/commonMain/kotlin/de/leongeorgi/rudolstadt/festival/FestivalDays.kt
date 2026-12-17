package de.leongeorgi.rudolstadt.festival

import kotlinx.datetime.*
import kotlinx.serialization.Serializable

@Serializable
data class ProgramDay(
    val id: String,
    val year: Int,
    val month: Int,
    val day: Int,
    val start: Double,
    val end: Double,
)

internal class FestivalCalendar(private val rules: ProgramRules) {
    private val zone = FestivalTime.timeZone(rules.zone)
    private val earliest = rules.earliestDate?.let(LocalDate::parse)
    private val byDate = mutableMapOf<LocalDate, OccurrenceDay>()
    val days: List<ProgramDay>
        get() = byDate.values.map { it.date }.sortedBy { it.start }

    fun dayFor(event: ProgramOccurrence): OccurrenceDay? {
        val timestamp = event.startTimestamp ?: event.knownDateTimestamp ?: return null
        val local = FestivalTime.local(timestamp, zone)
        val date =
            if (event.startTimestamp != null && local.hour < rules.boundaryHour)
                local.date.minus(DatePeriod(days = 1))
            else local.date
        if (earliest != null && date < earliest) return null
        return byDate.getOrPut(date) {
            val next = date.plus(DatePeriod(days = 1))
            OccurrenceDay(
                ProgramDay(
                    date.toString(), date.year, date.month.number, date.day,
                    boundary(date), boundary(next),
                )
            )
        }
    }

    private fun boundary(date: LocalDate): Double =
        date.atTime(rules.boundaryHour, 0).toInstant(zone).epochSeconds.toDouble()
}

object FestivalDays {
    fun current(days: List<ProgramDay>, now: Double): ProgramDay? = days.firstOrNull {
        now >= it.start && now < it.end
    }

    internal fun hour(event: ProgramOccurrence): Int {
        val start = event.startTimestamp ?: return 0
        val day = event.assignedDay?.date
        if (day != null) {
            val zone = FestivalTime.timeZone(event.zoneID)
            val midnight = FestivalTime.local(day.start, zone).date.atStartOfDayIn(zone).epochSeconds
            return ((start - midnight) / 3600).toInt()
        }
        val hour = FestivalTime.local(start, event.zoneID).hour
        return if (hour < 5) hour + 24 else hour
    }

    internal fun day(event: ProgramOccurrence): Int {
        event.assignedDay?.date?.day?.takeIf { it > 0 }?.let { return it }
        val known = event.knownDateTimestamp ?: return 0
        val start = event.startTimestamp
        return FestivalTime.local(known, event.zoneID).day -
            if (start != null && FestivalTime.local(start, event.zoneID).hour < 5) 1 else 0
    }
}

@Serializable
data class MapPoint(val x: Double, val y: Double) {
    val isValid
        get() = x.isFinite() && y.isFinite() && x in 0.0..1.0 && y in 0.0..1.0
}
