package de.leongeorgi.rudolstadt.festival

import de.leongeorgi.rudolstadt.planning.*

data class ProgramWalkingTransfer(val transfer: Transfer, val approximate: Boolean)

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

class ProgramDistanceCatalog(
    val estimator: TransferEstimator,
    coordinates: List<ProgramCoordinate>,
    private val knownPlaceIDs: Set<String>,
    val eligibleIDs: Set<Long>,
) : TransferSource {
    override fun transfer(from: String, to: String): Transfer? =
        walking(from, to)?.transfer

    private val coordinates = coordinates.associate { it.placeKey to it.coordinate }

    fun walking(from: String, to: String): ProgramWalkingTransfer? {
        if (from !in knownPlaceIDs || to !in knownPlaceIDs) return null
        return estimator.estimate(from, to)?.let {
            ProgramWalkingTransfer(
                it,
                coordinates[from]?.isApproximate == true || coordinates[to]?.isApproximate == true,
            )
        }
    }
}
