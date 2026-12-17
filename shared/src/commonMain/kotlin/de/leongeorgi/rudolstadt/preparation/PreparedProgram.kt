package de.leongeorgi.rudolstadt.preparation

import de.leongeorgi.rudolstadt.discovery.ProgramSimilarityCatalog
import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.*

class PreparedProgram internal constructor(
    val program: FestivalProgram,
    val days: List<ProgramDay>,
    val groupings: List<ProgramGrouping>,
    val locations: PreparedPlaces,
    val tags: List<ProgramTag>,
    matrix: WalkingDistanceMatrix,
    val similarities: ProgramSimilarityCatalog?,
    automaticPlanning: Boolean,
) {
    val hasSummaries = program.artists.any { it.summaries.isNotEmpty() }
    val distances: ProgramDistanceCatalog?
    val planning: ProgramDistanceCatalog?

    init {
        val catalog =
            ProgramDistanceCatalog(
                TransferEstimator(program.places, matrix),
                locations.coordinates,
                program.events
                    .filter {
                        it.startTimestamp != null &&
                            it.stage.isMetadataAvailable &&
                            it.eventDuration != null
                    }
                    .map { it.eventID }
                    .toSet(),
            )
        distances = catalog.takeUnless { locations.coordinates.isEmpty() && matrix.placeIDs.isEmpty() }
        planning = catalog.takeIf { automaticPlanning }
    }
}
