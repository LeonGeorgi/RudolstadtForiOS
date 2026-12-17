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
        val coordinates = locations.coordinates
        val valid = program.places.filter { it.isMetadataAvailable }
        val known = valid.map { it.placeKey }.toSet()
        val points =
            valid.map { PlaceLocation(it.placeKey, it.latitude, it.longitude) } +
                coordinates
                    .filter { it.placeKey !in known }
                    .map {
                        PlaceLocation(it.placeKey, it.coordinate.latitude, it.coordinate.longitude)
                    }
        val catalog =
            ProgramDistanceCatalog(
                TransferEstimator(points, matrix),
                coordinates,
                program.places.map { it.placeKey }.toSet(),
                program.events
                    .filter {
                        it.startTimestamp != null &&
                            it.stage.isMetadataAvailable &&
                            it.eventDuration != null
                    }
                    .map { it.eventID }
                    .toSet(),
            )
        distances = catalog.takeUnless { coordinates.isEmpty() && matrix.placeIDs.isEmpty() }
        planning = catalog.takeIf { automaticPlanning }
    }
}
