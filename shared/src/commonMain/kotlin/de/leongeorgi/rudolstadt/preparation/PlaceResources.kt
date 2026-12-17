package de.leongeorgi.rudolstadt.preparation

import de.leongeorgi.rudolstadt.festival.*
import de.leongeorgi.rudolstadt.planning.WalkingDistanceMatrix

class PreparedPlaces internal constructor(
    internal val places: List<ProgramPlace>,
    internal val areas: List<ProgramArea>,
    val admission: List<ProgramCategory>,
    val mapCategories: List<ProgramCategory>,
    val mapAssignments: Map<String, String>,
    val coordinates: List<ProgramCoordinate>,
    val links: Map<String, List<ProgramLink>>,
)

class PlaceResources(
    val matrix: WalkingDistanceMatrix,
    private val supplementaryPlaces: List<ProgramSupplementaryPlace>,
    private val planCategories: List<ProgramCategory>,
) {
    internal fun prepare(input: FestivalProgram, rules: ProgramRules): PreparedPlaces {
        val validPlaces = input.places.filter { it.isMetadataAvailable }
        val extras = input.sitePlan?.locations.orEmpty().filter { it.stageID == null }
        val coordinates = coordinates(validPlaces, extras, input.sitePlan?.coordinateSourceURL)
        val admission = if (rules.includesAdmission) admissionCategories else emptyList()
        val categories =
            if (input.sitePlan != null) planCategories.toMutableList()
            else admission.map { it.copy(systemImageName = "music.mic") }.toMutableList()
        val assignments = linkedMapOf<String, String>()
        if (input.sitePlan != null)
            input.sitePlan.locations.forEach {
                assignments[it.stageID?.let { id -> "n:$id" } ?: "t:${it.id}"] = it.category
            }
        else validPlaces.forEach { assignments[it.placeKey] = it.typeCode.toString() }
        supplementaryPlaces.forEach { extra ->
            extra.category?.let { category ->
                if (categories.none { it.categoryID == category.categoryID }) categories += category
                assignments[extra.place.placeKey] = category.categoryID
            }
        }
        val areas = if (rules.includesAreas) input.areas else emptyList()
        val places =
            (validPlaces + supplementaryPlaces.map { it.asPlace() } + extras.map { it.asPlace() })
                .map { place ->
                    val coordinate = coordinates[place.placeKey]
                    place.copy(
                        defaultLanguage = rules.defaultLanguage,
                        latitude = coordinate?.latitude ?: place.latitude,
                        longitude = coordinate?.longitude ?: place.longitude,
                        locationIsApproximate =
                            coordinate?.isApproximate ?: place.locationIsApproximate,
                        area =
                            place.area?.takeIf { area -> areas.any { it.areaID == area.areaID } },
                        admission =
                            admission
                                .firstOrNull { it.categoryID == place.typeCode.toString() }
                                ?.takeIf { place in validPlaces },
                        mapGrouping =
                            categories.firstOrNull { it.categoryID == assignments[place.placeKey] },
                    )
                }
        return PreparedPlaces(
            places, areas, admission, categories, assignments,
            coordinates.map { ProgramCoordinate(it.key, it.value) },
            supplementaryPlaces.associate { it.place.placeKey to it.links },
        )
    }

    private fun ProgramSupplementaryPlace.asPlace() =
        place.copy(
            descriptions = descriptions,
            latitude = coordinate?.latitude ?: Double.NaN,
            longitude = coordinate?.longitude ?: Double.NaN,
            locationIsApproximate = coordinate?.isApproximate ?: false,
            mapGrouping = category,
        )

    private fun PlanLocation.asPlace() =
        ProgramPlace(
            "t:$id",
            bilingual(nameDE, nameEN),
            ProgramContent(bilingual(noteDE, noteEN)),
            stageCode = reference,
        )

    private fun coordinates(
        validPlaces: List<ProgramPlace>,
        extras: List<PlanLocation>,
        sourceURL: String?,
    ): Map<String, PlanCoordinate> {
        val coordinates = linkedMapOf<String, PlanCoordinate>()
        validPlaces
            .filter { it.hasUsableLocation }
            .forEach { place ->
                coordinates[place.placeKey] =
                    PlanCoordinate(
                        place.latitude,
                        place.longitude,
                        place.locationIsApproximate,
                        sourceURL,
                    )
            }
        extras.forEach { place -> place.coordinate?.let { coordinates["t:${place.id}"] = it } }
        supplementaryPlaces.forEach { place ->
            place.coordinate?.let { coordinates[place.place.placeKey] = it }
        }
        return coordinates
    }

    private val admissionCategories =
        listOf(
            ProgramCategory(
                "1",
                bilingual("Dauerkarte", "Festival ticket"),
                tintHex = "#BA5661",
                darkTintHex = "#DA8188",
            ),
            ProgramCategory(
                "2",
                bilingual("Dauer- und Tageskarte", "Day and festival ticket"),
                tintHex = "#078393",
                darkTintHex = "#4EABBA",
            ),
            ProgramCategory(
                "3",
                bilingual("Sonstige", "Other"),
                tintHex = "#64619B",
                darkTintHex = "#9392C8",
            ),
        )
}
