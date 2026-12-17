package de.leongeorgi.rudolstadt.discovery

import de.leongeorgi.rudolstadt.festival.ProgramArtist
import de.leongeorgi.rudolstadt.festival.ProgramEvent
import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import de.leongeorgi.rudolstadt.profile.ArtistPreference
import de.leongeorgi.rudolstadt.profile.ProfileState
import de.leongeorgi.rudolstadt.profile.SharedProfile

class FriendContribution
private constructor(
    val profile: SharedProfile,
    val event: ProgramOccurrence?,
    val preference: ArtistPreference?,
    val score: Int,
) {
    internal constructor(
        profile: SharedProfile,
        event: ProgramOccurrence,
    ) : this(profile, event, null, 16)

    internal constructor(
        profile: SharedProfile,
        preference: ArtistPreference,
    ) : this(profile, null, preference, preference.rating * preference.rating)

    val key =
        profile.profileID +
            (event?.let { "-saved-" + it.eventID } ?: "-rating-" + preference?.artistID)
}

class FriendRecommendation
internal constructor(
    val artist: ProgramArtist,
    val contributions: List<FriendContribution>,
) {
    val score = contributions.sumOf { it.score }
    val highlightedEventID = contributions.firstNotNullOfOrNull { it.event?.eventID }
}

class FriendProfileRating(val artist: ProgramArtist, val preference: ArtistPreference)

// Keep each client's chronological and localized display order when splitting the profile.
class FriendProfileContent(
    val saved: List<ProgramOccurrence>,
    val ratings: List<FriendProfileRating>,
    own: ProfileState,
    recommendations: List<FriendRecommendation>,
) {
    val shared: List<ProgramOccurrence>
    val discoveries: List<ProgramOccurrence>
    val discoveryRatings: List<FriendProfileRating>
    val hasDiscoveries: Boolean
        get() = discoveries.isNotEmpty() || discoveryRatings.isNotEmpty()

    init {
        val (common, newEvents) = saved.partition { it.eventID in own.saved }
        shared = common
        discoveries = newEvents
        val withConcert = newEvents.mapTo(mutableSetOf()) { it.artist.artistID }
        val byArtist = ratings.associateBy { it.artist.artistID }
        discoveryRatings = recommendations.mapNotNull { recommendation ->
            val id = recommendation.artist.artistID
            if (id in withConcert || recommendation.contributions.none { it.preference != null })
                null
            else byArtist[id]
        }
    }
}

/** Host-supplied locale collation, keeping each platform's exact display ordering. */
interface TextCollation {
    fun compare(a: String, b: String): Int
}

class FriendDiscovery(
    artists: List<ProgramArtist>,
    private val events: List<ProgramOccurrence>,
    displayName: (ProgramArtist) -> String,
) {
    private val artistsByID = artists.filter { it.isMetadataAvailable }.associateBy { it.artistID }
    private val names = artistsByID.mapValues { displayName(it.value) }
    private val eventsByArtist =
        events.filter { it.eligibleForPlanning }.groupBy { it.artist.artistID }
    private val occurrenceOrder =
        compareBy<ProgramOccurrence> { it.festivalDayNumber }.thenBy { it.startMinute }

    fun recommendations(
        profiles: List<SharedProfile>,
        own: ProfileState,
        collation: TextCollation? = null,
        profileName: (SharedProfile) -> String = { it.badgeName ?: it.title },
    ): List<FriendRecommendation> {
        val excluded =
            events.filter { it.eventID in own.saved }.mapTo(mutableSetOf()) { it.artist.artistID }
        val contributions = mutableMapOf<Long, MutableList<FriendContribution>>()
        for (profile in profiles) {
            val savedIDs = profile.saved.toSet()
            val saved =
                eventsByArtist
                    .mapNotNull { (artist, shows) ->
                        shows
                            .asSequence()
                            .filter { it.eventID in savedIDs }
                            .minWithOrNull(occurrenceOrder)
                            ?.let { artist to it }
                    }
                    .toMap()
            val preferences = profile.preferences.associateBy { it.artistID }
            for (artist in saved.keys + preferences.keys) {
                if (artist !in artistsByID || artist in excluded || (own.ratings[artist] ?: 0) != 0)
                    continue
                val bookmark = saved[artist]?.let { FriendContribution(profile, it) }
                val rating =
                    preferences[artist]
                        ?.takeIf { it.rating > 0 }
                        ?.let { FriendContribution(profile, it) }
                val best = listOfNotNull(bookmark, rating).maxByOrNull { it.score } ?: continue
                contributions.getOrPut(artist) { mutableListOf() }.add(best)
            }
        }

        fun compareNames(a: String, b: String) =
            collation?.compare(a, b) ?: a.lowercase().compareTo(b.lowercase())
        val displayNames = profiles.associate { it.profileID to profileName(it) }
        val contributionOrder =
            Comparator<FriendContribution> { a, b ->
                val nameA = displayNames.getValue(a.profile.profileID)
                val nameB = displayNames.getValue(b.profile.profileID)
                when {
                    a.score != b.score -> b.score.compareTo(a.score)
                    nameA != nameB -> compareNames(nameA, nameB)
                    else -> a.key.compareTo(b.key)
                }
            }
        return contributions
            .map { (id, values) ->
                FriendRecommendation(artistsByID.getValue(id), values.sortedWith(contributionOrder))
            }
            .sortedWith { a, b ->
                b.score.compareTo(a.score).takeIf { it != 0 }
                    ?: b.contributions.size.compareTo(a.contributions.size).takeIf { it != 0 }
                    ?: compareNames(
                        names.getValue(a.artist.artistID),
                        names.getValue(b.artist.artistID),
                    )
            }
    }
}

object ScheduleFilter {
    fun occurrences(
        events: List<ProgramOccurrence>,
        filter: String,
        saved: Set<Long>,
        positiveArtists: Set<Long>,
        recommended: Set<Long>,
    ): List<ProgramOccurrence> = events.filter {
        includes(it.eventID, it.artist.artistID, filter, saved, positiveArtists, recommended)
    }

    fun eventIDs(
        events: List<ProgramEvent>,
        filter: String,
        saved: Set<Long>,
        positiveArtists: Set<Long>,
        recommended: Set<Long>,
    ): List<Long> =
        events
            .filter {
                includes(it.id, it.artistID, filter, saved, positiveArtists, recommended)
            }
            .map { it.id }

    private fun includes(
        id: Long,
        artistID: Long,
        filter: String,
        saved: Set<Long>,
        positiveArtists: Set<Long>,
        recommended: Set<Long>,
    ): Boolean =
        when (filter) {
            "saved" -> id in saved
            "interesting" -> id in saved || artistID in positiveArtists
            "optimal" -> id in saved || id in recommended
            else -> true
        }
}
