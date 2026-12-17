package de.leongeorgi.rudolstadt.discovery

import de.leongeorgi.rudolstadt.festival.ProgramArtist

data class SimilarArtistIDs(val artistID: Long, val similarIDs: List<Long>)

class ProgramSimilarityCatalog(values: List<SimilarArtistIDs>) {
    private val values = values.associate { it.artistID to it.similarIDs }

    fun similarArtists(id: Long, artists: List<ProgramArtist>, limit: Int): List<ProgramArtist> =
        matchingArtists(id, artists.associateBy { it.artistID }, limit)

    internal fun matchingArtists(
        id: Long,
        artists: Map<Long, ProgramArtist>,
        limit: Int,
    ): List<ProgramArtist> =
        if (limit <= 0) emptyList()
        else
            values[id]
                .orEmpty()
                .asSequence()
                .filter { it != id }
                .mapNotNull { artists[it] }
                .filter { !it.hiddenFromArtistList }
                .take(limit)
                .toList()
}
