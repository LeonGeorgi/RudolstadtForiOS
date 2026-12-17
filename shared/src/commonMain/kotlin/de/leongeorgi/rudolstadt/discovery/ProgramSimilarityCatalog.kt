package de.leongeorgi.rudolstadt.discovery

import de.leongeorgi.rudolstadt.festival.ProgramArtist
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
data class ProgramSimilarityCatalog(
    val festivalYear: Int,
    val similarArtistIDsByArtistID: Map<Long, List<Long>>,
) {
    companion object {
        private val json = Json { ignoreUnknownKeys = true }

        @Throws(Exception::class)
        fun decode(source: String): ProgramSimilarityCatalog = json.decodeFromString(source)
    }

    fun similarArtists(id: Long, artists: List<ProgramArtist>, limit: Int): List<ProgramArtist> =
        matchingArtists(id, artists.associateBy { it.artistID }, limit)

    internal fun matchingArtists(
        id: Long,
        artists: Map<Long, ProgramArtist>,
        limit: Int,
    ): List<ProgramArtist> =
        if (limit <= 0) emptyList()
        else
            similarArtistIDsByArtistID[id]
                .orEmpty()
                .asSequence()
                .filter { it != id }
                .mapNotNull { artists[it] }
                .filter { !it.hiddenFromArtistList }
                .take(limit)
                .toList()
}
