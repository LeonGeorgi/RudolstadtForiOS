package de.leongeorgi.rudolstadt.planning

import de.leongeorgi.rudolstadt.festival.ProgramCoordinate

data class ProgramWalkingTransfer(val transfer: Transfer, val approximate: Boolean)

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
