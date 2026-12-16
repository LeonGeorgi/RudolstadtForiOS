package de.leongeorgi.rudolstadt.discovery

import de.leongeorgi.rudolstadt.festival.ProgramArtist
import de.leongeorgi.rudolstadt.festival.ProgramEvent
import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import de.leongeorgi.rudolstadt.profile.ArtistPreference
import kotlinx.serialization.Serializable

@Serializable
data class FriendProfile(
    val id: String,
    val displayName: String,
    val savedEventIDs: List<Long>,
    val artistPreferences: List<ArtistPreference>,
)

@Serializable
data class FriendContribution(
    val profileID: String,
    val artistID: Long,
    val eventID: Long? = null,
    val rating: Int? = null,
    val score: Int,
) {
    val id
        get() = if (eventID != null) "$profileID-saved-$eventID" else "$profileID-rating-$artistID"
}

@Serializable
data class FriendRecommendation(
    val artistID: Long,
    val contributions: List<FriendContribution>,
    val score: Int,
)

/** Host-supplied locale collation, keeping each platform's exact display ordering. */
interface TextCollation {
    fun compare(a: String, b: String): Int
}

class FriendDiscovery(
    artists: List<ProgramArtist>,
    private val events: List<ProgramOccurrence>,
    displayName: (ProgramArtist) -> String,
) {
    private val names =
        artists.associate { it.artistID to if (it.isMetadataAvailable) displayName(it) else null }
    private val eventsByArtist =
        events.filter { it.eligibleForPlanning }.groupBy { it.artist.artistID }

    fun recommendations(
        profiles: List<FriendProfile>,
        savedEventIDs: Set<Long>,
        ratings: Map<Long, Int>,
        collation: TextCollation? = null,
    ): List<FriendRecommendation> {
        val excluded =
            events.filter { it.eventID in savedEventIDs }.map { it.artist.artistID }.toSet() +
                ratings.filterValues { it != 0 }.keys
        val profilesByID = profiles.associateBy { it.id }
        val contributions = mutableMapOf<Long, MutableList<FriendContribution>>()
        profiles.forEach { profile ->
            val saved =
                eventsByArtist
                    .mapNotNull { (artist, events) ->
                        events
                            .filter { it.eventID in profile.savedEventIDs }
                            .minWithOrNull(
                                compareBy<ProgramOccurrence> { it.festivalDayNumber }
                                    .thenBy { it.startMinute }
                            )
                            ?.let { artist to it }
                    }
                    .toMap()
            val preferences = profile.artistPreferences.associateBy { it.artistID }
            (saved.keys + preferences.keys)
                .filter { it !in excluded }
                .forEach { artist ->
                    val savedContribution =
                        saved[artist]?.let {
                            FriendContribution(profile.id, artist, eventID = it.eventID, score = 16)
                        }
                    val ratedContribution =
                        preferences[artist]
                            ?.takeIf { it.rating > 0 }
                            ?.let {
                                FriendContribution(
                                    profile.id,
                                    artist,
                                    rating = it.rating,
                                    score = it.rating * it.rating,
                                )
                            }
                    val contribution =
                        listOfNotNull(savedContribution, ratedContribution).maxByOrNull { it.score }
                    if (contribution != null)
                        contributions.getOrPut(artist) { mutableListOf() }.add(contribution)
                }
        }
        fun compareNames(a: String, b: String) =
            collation?.compare(a, b) ?: a.lowercase().compareTo(b.lowercase())
        val contributionOrder =
            Comparator<FriendContribution> { a, b ->
                val score = b.score.compareTo(a.score)
                val nameA = profilesByID[a.profileID]?.displayName.orEmpty()
                val nameB = profilesByID[b.profileID]?.displayName.orEmpty()
                if (score != 0) score
                else if (nameA != nameB) compareNames(nameA, nameB) else a.id.compareTo(b.id)
            }
        return contributions
            .mapNotNull { (artist, values) ->
                if (names[artist] == null) null
                else
                    FriendRecommendation(
                        artist,
                        values.sortedWith(contributionOrder),
                        values.sumOf { it.score },
                    )
            }
            .sortedWith(
                Comparator { a, b ->
                    b.score.compareTo(a.score).takeIf { it != 0 }
                        ?: b.contributions.size.compareTo(a.contributions.size).takeIf { it != 0 }
                        ?: compareNames(
                            names[a.artistID].orEmpty(),
                            names[b.artistID].orEmpty(),
                        )
                }
            )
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
