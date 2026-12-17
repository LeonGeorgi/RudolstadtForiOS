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

@Serializable data class DayAssignment(val days: List<ProgramDay>, val eventDays: Map<Long, String>)

object FestivalDays {
    fun current(days: List<ProgramDay>, now: Double): ProgramDay? = days.firstOrNull {
        now >= it.start && now < it.end
    }

    fun assign(
        events: List<ProgramOccurrence>,
        zone: String,
        boundaryHour: Int,
        earliestDate: String?,
    ): DayAssignment {
        val tz = FestivalTime.timeZone(zone)
        val earliest = earliestDate?.let(LocalDate::parse)
        val days = mutableMapOf<String, ProgramDay>()
        val assignments = mutableMapOf<Long, String>()
        events.forEach { event ->
            val date = (event.startTimestamp ?: event.knownDateTimestamp)?.let { FestivalTime.local(it, tz) }
            if (date != null) {
                val logicalDate =
                    if (event.startTimestamp != null && date.hour < boundaryHour)
                        date.date.minus(DatePeriod(days = 1))
                    else date.date
                if (earliest == null || logicalDate >= earliest) {
                    val id = logicalDate.toString()
                    if (id !in days) {
                        val start =
                            logicalDate
                                .atTime(boundaryHour, 0)
                                .toInstant(tz)
                                .epochSeconds
                                .toDouble()
                        val end =
                            logicalDate
                                .plus(DatePeriod(days = 1))
                                .atTime(boundaryHour, 0)
                                .toInstant(tz)
                                .epochSeconds
                                .toDouble()
                        days[id] =
                            ProgramDay(
                                id,
                                logicalDate.year,
                                logicalDate.month.number,
                                logicalDate.day,
                                start,
                                end,
                            )
                    }
                    assignments[event.eventID] = id
                }
            }
        }
        return DayAssignment(days.values.sortedBy { it.start }, assignments)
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
data class MapGeometry(
    val id: String,
    val placeIDs: List<String>,
    val coordinates: List<PlaceLocation> = emptyList(),
    val positions: List<MapPoint> = emptyList(),
    val width: Double? = null,
    val height: Double? = null,
)

@Serializable
data class MapPoint(val x: Double, val y: Double) {
    val isValid
        get() = x.isFinite() && y.isFinite() && x in 0.0..1.0 && y in 0.0..1.0
}

object MapValidation {
    fun valid(maps: List<MapGeometry>, defaultID: String, places: Set<String>): Boolean {
        if (
            maps.isEmpty() ||
                maps.map { it.id }.toSet().size != maps.size ||
                maps.none { it.id == defaultID }
        )
            return false
        return maps.all { map ->
            map.placeIDs.all { it in places } &&
                map.coordinates.all {
                    it.latitude.isFinite() &&
                        it.longitude.isFinite() &&
                        it.latitude in -90.0..90.0 &&
                        it.longitude in -180.0..180.0
                } &&
                map.positions.all { it.isValid } &&
                (map.width == null || (map.width.isFinite() && map.width > 0)) &&
                (map.height == null || (map.height.isFinite() && map.height > 0))
        }
    }
}
