package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.discovery.*
import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.*
import de.leongeorgi.rudolstadt.profile.ProfileState
import de.leongeorgi.rudolstadt.profile.SharedProfile
import kotlinx.datetime.*

data class TimelineColumn(val place: ProgramPlace, val events: List<ProgramOccurrence>)

data class ProgramTimelineData(
    val ticks: List<Double>,
    val columns: List<TimelineColumn>,
    val firstStart: Double?,
)

enum class TimelineLayout {
    STACKED,
    POSITIONED,
}

object ProgramTimeline {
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
                        return@map TimelineColumn(place, values)
                    }
                    val sorted = values.sortedWith(
                        compareBy<ProgramOccurrence> { it.startTimestamp }
                            .thenByDescending(::end)
                            .thenBy { it.eventID }
                    )
                    var cursor = Double.NEGATIVE_INFINITY
                    val visible = mutableListOf<ProgramOccurrence>()
                    for (event in sorted) {
                        val start = event.startTimestamp ?: continue
                        if (start < cursor) continue
                        visible.add(event)
                        cursor = end(event) ?: start
                    }
                    TimelineColumn(place, visible)
                }
                .sortedWith { a, b ->
                    if (placePrecedes(a.place, b.place)) -1
                    else if (placePrecedes(b.place, a.place)) 1 else 0
                }
        return ProgramTimelineData(
            if (first != null && last != null) halfHours(first, last, zone) else emptyList(),
            columns,
            first,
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

enum class FriendProfileOrder {
    PROGRAM,
    PROFILE,
}

/** Retained with a program snapshot; indexes are built on first use, not at app startup. */
class ProgramDetailCatalog(
    private val program: FestivalProgram,
    val transfer: TransferSource,
    private val similarities: ProgramSimilarityCatalog?,
) {
    private val artistsByID by lazy { program.artists.associateBy { it.artistID } }
    private val eventsByArtist by lazy { program.events.groupBy { it.artist.artistID } }
    private val eventOrder by lazy {
        program.events.mapIndexed { index, event -> event.eventID to index }.toMap()
    }
    private val eventsByID by lazy { program.events.associateBy { it.eventID } }
    private val daysByPlace by lazy {
        program.events
            .groupBy { it.stage.placeKey }
            .mapValues { (_, shows) ->
                shows.groupBy { it.placeDayID() }.map { PlaceDayEvents(it.key, it.value) }
            }
    }
    private val nearbyByPlace by lazy {
        program.places.associate { place ->
            place.placeKey to lazy { findNearby(place.placeKey) }
        }
    }

    fun artistEvents(id: Long): List<ProgramOccurrence> = eventsByArtist[id].orEmpty()

    fun placeDays(id: String): List<PlaceDayEvents> = daysByPlace[id].orEmpty()

    fun nearby(id: String): List<NearbyPlace> = nearbyByPlace[id]?.value.orEmpty()

    fun similarArtists(id: Long, limit: Int): List<ProgramArtist> =
        similarities?.matchingArtists(id, artistsByID, limit).orEmpty()

    fun friendProfile(
        profile: SharedProfile,
        own: ProfileState,
        order: FriendProfileOrder,
        artistName: (ProgramArtist) -> String,
        collation: TextCollation? = null,
    ): FriendProfileContent {
        if (profile.year != program.year)
            return FriendProfileContent(emptyList(), emptyList(), own) { emptyList() }
        // Program order resolves repeated IDs once (last rating wins). Profile order preserves
        // entries.
        val saved: List<ProgramOccurrence>
        val ratings: List<FriendProfileRating>
        if (order == FriendProfileOrder.PROGRAM) {
            val ids = profile.saved.toSet()
            saved = program.events.filter { it.eventID in ids }.sortedWith(ProgramSchedule.order)
            val preferences = profile.preferences.associateBy { it.artistID }
            ratings =
                program.artists.mapNotNull { artist ->
                    preferences[artist.artistID]?.let { FriendProfileRating(artist, it) }
                }
        } else {
            saved =
                profile.saved
                    .mapNotNull(eventsByID::get)
                    .sortedWith(
                        compareBy<ProgramOccurrence> {
                                it.startTimestamp
                                    ?: it.knownDateTimestamp
                                    ?: Double.POSITIVE_INFINITY
                            }
                            .thenBy { it.eventID }
                    )
            ratings =
                profile.preferences.mapNotNull { rating ->
                    artistsByID[rating.artistID]?.let { FriendProfileRating(it, rating) }
                }
        }
        val sorted =
            ratings
                .filter { it.preference.rating != 0 }
                .sortedWith { a, b ->
                    val left = artistName(a.artist)
                    val right = artistName(b.artist)
                    collation?.compare(left, right) ?: left.compareTo(right)
                }
        return FriendProfileContent(saved, sorted, own) {
            FriendDiscovery(sorted.map { it.artist }, program.events) {
                    if (order == FriendProfileOrder.PROGRAM) artistName(it) else it.name
                }
                .recommendations(listOf(profile), own, collation)
        }
    }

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
        return FestivalDays.current(days.filter { it.id in available }, now)?.id
            ?: available.minOrNull().orEmpty()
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
        program.places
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
