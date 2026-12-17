package de.leongeorgi.rudolstadt.planning

import de.leongeorgi.rudolstadt.festival.PlanCoordinate

data class ProgramWalkingTransfer(val transfer: Transfer, val approximate: Boolean)

class ProgramDistanceCatalog(
    private val estimator: TransferEstimator,
    private val coordinates: Map<String, PlanCoordinate>,
    val eligibleIDs: Set<Long>,
) : TransferSource {
    override fun transfer(from: String, to: String): Transfer? =
        walking(from, to)?.transfer

    fun walking(from: String, to: String): ProgramWalkingTransfer? {
        if (from !in estimator.locations || to !in estimator.locations) return null
        return estimator.estimate(from, to)?.let {
            ProgramWalkingTransfer(
                it,
                coordinates[from]?.isApproximate == true || coordinates[to]?.isApproximate == true,
            )
        }
    }
}
