package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.discovery.ProgramSimilarityCatalog
import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.*
import kotlinx.datetime.*

data class TimelineItem(val event: ProgramOccurrence?, val gapSeconds: Double = 0.0)

data class TimelineColumn(val place: ProgramPlace, val items: List<TimelineItem>)

data class ProgramTimelineData(val ticks: List<Double>, val columns: List<TimelineColumn>)

data class ProgramTimelineDay(val day: OccurrenceDay, val timeline: ProgramTimelineData)

enum class TimelineLayout {
    STACKED,
    POSITIONED,
}

object ProgramTimeline {
    fun buildDays(
        events: List<ProgramOccurrence>,
        days: List<OccurrenceDay>,
        zone: String,
        placePrecedes: (ProgramPlace, ProgramPlace) -> Boolean,
    ): List<ProgramTimelineDay> {
        val grouped =
            events.filter { it.startTimestamp != null }.groupBy { it.assignedDay?.date?.id }
        return days.map { day ->
            ProgramTimelineDay(
                day,
                build(
                    grouped[day.date.id].orEmpty(),
                    zone,
                    TimelineLayout.STACKED,
                    placePrecedes = placePrecedes,
                ),
            )
        }
    }

    fun build(
        events: List<ProgramOccurrence>,
        zone: String,
        layout: TimelineLayout,
        placePrecedes: (ProgramPlace, ProgramPlace) -> Boolean,
    ): ProgramTimelineData {
        fun end(event: ProgramOccurrence) =
            event.startTimestamp?.plus((event.eventDuration?.minutes ?: 60).coerceAtLeast(0) * 60.0)
        val first = events.mapNotNull { it.startTimestamp }.minOrNull()
        val last = events.mapNotNull(::end).maxOrNull()
        val columns =
            events
                .groupBy { it.stage }
                .map { (place, values) ->
                    // Positioned tiles retain input order, including overlapping events.
                    if (layout == TimelineLayout.POSITIONED) {
                        return@map TimelineColumn(place, values.map { TimelineItem(it) })
                    }
                    val sorted = values.sortedWith { a, b ->
                        if (
                            a.startTimestamp != null &&
                                b.startTimestamp != null &&
                                a.startTimestamp == b.startTimestamp
                        )
                            compareValues(end(b), end(a)).takeIf { it != 0 }
                                ?: a.eventID.compareTo(b.eventID)
                        else if (ProgramSchedule.precedes(a, b)) -1
                        else if (ProgramSchedule.precedes(b, a)) 1 else 0
                    }
                    var cursor = first
                    val items = mutableListOf<TimelineItem>()
                    for (event in sorted) {
                        val start = event.startTimestamp ?: continue
                        if (cursor != null && start < cursor) continue
                        if (cursor != null && cursor < start)
                            items.add(TimelineItem(null, start - cursor))
                        items.add(TimelineItem(event))
                        end(event)?.let { if (cursor == null || it > cursor) cursor = it }
                    }
                    TimelineColumn(place, items)
                }
                .sortedWith { a, b ->
                    if (placePrecedes(a.place, b.place)) -1
                    else if (placePrecedes(b.place, a.place)) 1 else 0
                }
        return ProgramTimelineData(
            if (first != null && last != null) halfHours(first, last, zone) else emptyList(),
            columns,
        )
    }

    fun halfHours(start: Double, end: Double, zone: String): List<Double> {
        val local = FestivalTime.local(start, zone)
        var cursor =
            local.date
                .atTime(local.hour, local.minute / 30 * 30)
                .toInstant(FestivalTime.timeZone(zone))
                .epochSeconds
                .toDouble()
        return buildList {
            while (cursor < end) {
                add(cursor)
                cursor += 1800
            }
            add(cursor)
        }
    }
}

data class ArtistEventConflicts(val eventID: Long, val events: List<ProgramOccurrence>)

data class PlaceDayEvents(val dayID: String, val events: List<ProgramOccurrence>)

data class NearbyPlace(val place: ProgramPlace, val transfer: Transfer)

/** Retained with a program snapshot; indexes are built on first use, not at app startup. */
class ProgramDetailCatalog(
    private val artists: List<ProgramArtist>,
    private val places: List<ProgramPlace>,
    private val events: List<ProgramOccurrence>,
    private val transfer: TransferSource,
    private val similarities: ProgramSimilarityCatalog?,
) {
    private val artistsByID by lazy { artists.associateBy { it.artistID } }
    private val eventsByArtist by lazy { events.groupBy { it.artist.artistID } }
    private val eventOrder by lazy {
        events.mapIndexed { index, event -> event.eventID to index }.toMap()
    }
    private val eventsByID by lazy { events.associateBy { it.eventID } }
    private val daysByPlace by lazy {
        events
            .groupBy { it.stage.placeKey }
            .mapValues { (_, shows) ->
                shows.groupBy { it.placeDayID() }.map { PlaceDayEvents(it.key, it.value) }
            }
    }
    private val nearbyByPlace by lazy {
        places.associate { place ->
            place.placeKey to lazy { findNearby(place.placeKey) }
        }
    }

    fun artistEvents(id: Long): List<ProgramOccurrence> = eventsByArtist[id].orEmpty()

    fun placeDays(id: String): List<PlaceDayEvents> = daysByPlace[id].orEmpty()

    fun nearby(id: String): List<NearbyPlace> = nearbyByPlace[id]?.value.orEmpty()

    fun similarArtists(id: Long, limit: Int): List<ProgramArtist> =
        similarities?.matchingArtists(id, artistsByID, limit).orEmpty()

    fun conflicts(id: Long, saved: Set<Long>): List<ArtistEventConflicts> {
        val artistEvents = artistEvents(id)
        if (saved.isEmpty() || artistEvents.isEmpty())
            return artistEvents.map { ArtistEventConflicts(it.eventID, emptyList()) }
        val selected = saved.mapNotNull { eventsByID[it] }.sortedBy { eventOrder[it.eventID] }
        return artistEvents.map { event ->
            ArtistEventConflicts(event.eventID, selected.filter { conflictsWith(event, it) })
        }
    }

    private fun conflictsWith(event: ProgramOccurrence, other: ProgramOccurrence): Boolean {
        if (event.artist.artistID == other.artist.artistID) return false
        val duration = event.eventDuration?.minutes ?: return false
        val otherDuration = other.eventDuration?.minutes ?: return false
        return ProgramTransitions.assess(
                other,
                otherDuration,
                event,
                duration,
                TransitionPolicy.savedEventWarning,
                transfer,
            )
            .status == TransitionStatus.IMPOSSIBLE
    }

    fun initialPlaceDay(
        id: String,
        highlighted: Long?,
        days: List<ProgramDay>,
        now: Double,
    ): String {
        eventsByID[highlighted]?.assignedDay?.let {
            return it.date.id
        }
        val available = placeDays(id).map { it.dayID }.toSet()
        return days.firstOrNull { it.id in available && now >= it.start && now < it.end }?.id
            ?: available.sorted().firstOrNull().orEmpty()
    }

    private fun ProgramOccurrence.placeDayID(): String {
        assignedDay?.let {
            return it.date.id
        }
        val date = FestivalTime.local(knownDateTimestamp ?: return "", zoneID).date
        return if (startTimestamp != null && festivalHourValue >= 24)
            date.minus(DatePeriod(days = 1)).toString()
        else date.toString()
    }

    private fun findNearby(sourceID: String): List<NearbyPlace> =
        places
            .filter { it.placeKey != sourceID }
            .mapNotNull { place ->
                transfer
                    .transfer(sourceID, place.placeKey)
                    ?.takeIf { it.walkingMinutes <= 10 }
                    ?.let { NearbyPlace(place, it) }
            }
            .sortedBy { it.transfer.distanceInMeters }
            .take(10)
}
