package de.leongeorgi.rudolstadt.festival

data class ProgramGroup(val groupID: String, val titles: Map<String, String>)

data class ProgramGrouping(
    val groupingID: String,
    val titles: Map<String, String>,
    val groups: List<ProgramGroup>,
)

data class ProgramCoordinate(val placeKey: String, val coordinate: PlanCoordinate)

data class ProgramSupplementaryPlace(
    val place: ProgramPlace,
    val descriptions: ProgramContent?,
    val coordinate: PlanCoordinate?,
    val category: ProgramCategory?,
    val links: List<ProgramLink> = emptyList(),
)

data class ProgramTagPolicy(
    val discoveryOrder: List<String>?,
    val hiddenTimelineNames: Set<String>,
    val titleOverrides: Map<String, Map<String, String>>,
    val introductions: Map<String, Map<String, String>>,
)
