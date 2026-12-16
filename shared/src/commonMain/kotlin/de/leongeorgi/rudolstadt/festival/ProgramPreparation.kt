package de.leongeorgi.rudolstadt.festival

import de.leongeorgi.rudolstadt.discovery.CuratedArtistLinks
import de.leongeorgi.rudolstadt.discovery.MusicPreviewKind
import de.leongeorgi.rudolstadt.planning.*
import kotlinx.datetime.LocalDate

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

class PreparedProgram internal constructor(
    val program: FestivalProgram,
    val days: List<ProgramDay>,
    val groupings: List<ProgramGrouping>,
    val admission: List<ProgramCategory>,
    val mapCategories: List<ProgramCategory>,
    val mapAssignments: Map<String, String>,
    val coordinates: List<ProgramCoordinate>,
    val tags: List<ProgramTag>,
    supplementary: List<ProgramSupplementaryPlace>,
    matrix: WalkingDistanceMatrix,
    val similarities: ProgramSimilarityCatalog?,
    automaticPlanning: Boolean,
) {
    val placeLinks = supplementary.associate { it.place.placeKey to it.links }
    val hasSummaries = program.artists.any { it.summaries.isNotEmpty() }
    val distances: ProgramDistanceCatalog?
    val planning: ProgramDistanceCatalog?

    init {
        val valid = program.places.filter { it.isMetadataAvailable }
        val known = valid.map { it.placeKey }.toSet()
        val locations =
            valid.map { PlaceLocation(it.placeKey, it.latitude, it.longitude) } +
                coordinates
                    .filter { it.placeKey !in known }
                    .map {
                        PlaceLocation(it.placeKey, it.coordinate.latitude, it.coordinate.longitude)
                    }
        val catalog =
            ProgramDistanceCatalog(
                TransferEstimator(locations, matrix),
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

/** One common preparation path for remote data, old caches, archives and experiments. */
object ProgramPreparation {
    /**
     * Bind canonical catalog references and display context without rebuilding metadata providers.
     */
    @Throws(Exception::class)
    fun bindContext(
        input: FestivalProgram,
        days: List<OccurrenceDay>,
        zone: String,
        defaultLanguage: String,
    ): FestivalProgram {
        require(valid(input, days.map { it.date })) { "Invalid festival snapshot" }
        val artists =
            input.artists.map {
                if (it.defaultLanguage == defaultLanguage) it
                else it.copy(defaultLanguage = defaultLanguage)
            }
        val places =
            input.places.map {
                if (it.defaultLanguage == defaultLanguage) it
                else it.copy(defaultLanguage = defaultLanguage)
            }
        val artistsByID = artists.associateBy { it.artistID }
        val placesByID = places.associateBy { it.placeKey }
        val daysByID = days.associateBy { it.date.id }
        val events =
            input.events.map { original ->
                val artist = artistsByID.getValue(original.artist.artistID)
                val stage = placesByID[original.stage.placeKey] ?: original.stage
                val day = original.assignedDay?.date?.id?.let { daysByID[it] }
                if (
                    artist === original.artist &&
                        stage === original.stage &&
                        day == original.assignedDay &&
                        zone == original.zoneID
                )
                    original
                else original.copy(artist = artist, stage = stage, assignedDay = day, zoneID = zone)
            }
        return input.copy(
            artists = artists,
            places = places,
            events = events,
            year = days.firstOrNull()?.date?.year ?: input.year,
        )
    }

    @Throws(Exception::class)
    fun prepare(
        input: FestivalProgram,
        rules: ProgramRules,
        matrix: WalkingDistanceMatrix,
        similarities: ProgramSimilarityCatalog?,
        musicLinks: Map<String, CuratedArtistLinks>,
        taxonomy: List<ProgramGroup>,
        supplementaryPlaces: List<ProgramSupplementaryPlace>,
        planCategories: List<ProgramCategory>,
        tagPolicy: ProgramTagPolicy,
        normalizeLinkKey: (String) -> String,
        resolveURL: (String, Boolean) -> String?,
    ): PreparedProgram {
        val artists =
            input.artists.map { artist ->
                val music = musicLinks[artist.name] ?: musicLinks[normalizeLinkKey(artist.name)]
                val content =
                    if (music == null) artist.content
                    else {
                        val links =
                            listOf(
                                    "spotify" to music.spotifyURL,
                                    "appleMusic" to music.appleMusicURL,
                                )
                                .mapNotNull { (id, url) ->
                                    url?.let { resolveURL(it, true) }
                                        ?.let { ProgramLink(id, mapOf("en" to id), it) }
                                }
                        val previewURL = music.previewURL?.let { resolveURL(it, false) }
                        artist.content.copy(
                            links = artist.content.links + links,
                            previewKind =
                                when (music.preview) {
                                    MusicPreviewKind.AUTOMATIC -> artist.content.previewKind
                                    MusicPreviewKind.SONG_URL ->
                                        if (previewURL == null) MusicPreviewKind.DISABLED
                                        else MusicPreviewKind.SONG_URL
                                    MusicPreviewKind.DISABLED -> MusicPreviewKind.DISABLED
                                },
                            previewURL =
                                if (music.preview == MusicPreviewKind.AUTOMATIC)
                                    artist.content.previewURL
                                else previewURL,
                        )
                    }
                artist.copy(content = content, defaultLanguage = rules.defaultLanguage)
            }
        val validPlaces = input.places.filter { it.isMetadataAvailable }
        val extras = input.sitePlan?.locations.orEmpty().filter { it.stageID == null }
        val coordinates = linkedMapOf<String, PlanCoordinate>()
        validPlaces
            .filter { it.hasUsableLocation }
            .forEach { place ->
                coordinates[place.placeKey] =
                    PlanCoordinate(
                        place.latitude,
                        place.longitude,
                        place.locationIsApproximate,
                        input.sitePlan?.coordinateSourceURL,
                    )
            }
        extras.forEach { place -> place.coordinate?.let { coordinates["t:${place.id}"] = it } }
        supplementaryPlaces.forEach { place ->
            place.coordinate?.let { coordinates[place.place.placeKey] = it }
        }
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
            (validPlaces +
                    supplementaryPlaces.map { extra ->
                        extra.place.copy(
                            descriptions = extra.descriptions,
                            latitude = extra.coordinate?.latitude ?: Double.NaN,
                            longitude = extra.coordinate?.longitude ?: Double.NaN,
                            locationIsApproximate = extra.coordinate?.isApproximate ?: false,
                            mapGrouping = extra.category,
                        )
                    } +
                    extras.map {
                        ProgramPlace(
                            "t:${it.id}",
                            bilingual(it.nameDE, it.nameEN),
                            ProgramContent(bilingual(it.noteDE, it.noteEN)),
                            stageCode = it.reference,
                        )
                    })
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
        val rawEvents =
            input.events.map { it.planningEvent(it.eventDuration?.minutes, true, false) }
        val assignment =
            FestivalDays.assign(rawEvents, rules.zone, rules.boundaryHour, rules.earliestDate)
        val days = assignment.days.associateBy { it.id }
        val durations = DurationResolver.resolve(rawEvents)
        val tags = tags(input.events, tagPolicy)
        val byTag = tags.associateBy { it.tagID }
        val byArtist = artists.associateBy { it.artistID }
        val byPlace = places.associateBy { it.placeKey }
        val events =
            input.events.map { event ->
                event.copy(
                    artist = byArtist[event.artist.artistID] ?: event.artist,
                    stage =
                        byPlace[event.stage.placeKey]
                            ?: event.stage.copy(defaultLanguage = rules.defaultLanguage),
                    tags = event.tags.mapNotNull { byTag[it.tagID] },
                    assignedDay =
                        assignment.eventDays[event.eventID]
                            ?.let { days[it] }
                            ?.let { OccurrenceDay(it) },
                    eventDuration = durations[event.eventID],
                    zoneID = rules.zone,
                )
            }
        val groupings =
            mutableListOf(
                ProgramGrouping(
                    "artist-kind",
                    bilingual("Künstlerarten", "Artist types"),
                    artistKinds,
                )
            )
        if (taxonomy.isNotEmpty())
            groupings += ProgramGrouping("genre", bilingual("Genres", "Genres"), taxonomy)
        val program = input.copy(artists = artists, areas = areas, places = places, events = events)
        require(valid(program, assignment.days)) { "Invalid prepared festival program" }
        return PreparedProgram(
            program,
            assignment.days,
            groupings,
            admission,
            categories,
            assignments,
            coordinates.map { ProgramCoordinate(it.key, it.value) },
            tags,
            supplementaryPlaces,
            matrix,
            similarities,
            rules.automaticPlanning,
        )
    }

    fun tags(events: List<ProgramOccurrence>, policy: ProgramTagPolicy): List<ProgramTag> =
        events
            .flatMap { it.tags }
            .distinctBy { it.tagID }
            .sortedWith { a, b ->
                fun rank(tag: ProgramTag) =
                    policy.discoveryOrder?.indexOf(tag.titles["de"])?.takeIf { it >= 0 }
                        ?: Int.MAX_VALUE
                val order = rank(a).compareTo(rank(b))
                if (order != 0) order else compareTagIDs(a.tagID, b.tagID)
            }
            .map { tag ->
                val name = tag.titles["de"].orEmpty()
                tag.copy(
                    titles = policy.titleOverrides[name] ?: tag.titles,
                    introductionTexts = tag.introductionTexts ?: policy.introductions[name],
                    isDiscoverable = policy.discoveryOrder?.contains(name) ?: true,
                    showsOnTimeline = name !in policy.hiddenTimelineNames,
                )
            }

    private fun compareTagIDs(a: String, b: String): Int {
        val first = a.toLongOrNull()
        val second = b.toLongOrNull()
        return if (first != null && second != null) first.compareTo(second) else a.compareTo(b)
    }

    fun valid(program: FestivalProgram, days: List<ProgramDay>): Boolean =
        program.eventDetails?.validFor(program.events.map { it.eventID }.toSet()) != false &&
            ProgramValidation.valid(
                program.events.map { it.planningEvent(it.eventDuration?.minutes, true, false) },
                program.artists.map { it.artistID },
                program.places.map { it.placeKey },
                days.map { it.id },
            ) &&
            days.all { day ->
                day.start.isFinite() &&
                    day.end.isFinite() &&
                    (day.end - day.start).isFinite() &&
                    day.end > day.start &&
                    runCatching { LocalDate(day.year, day.month, day.day) }.isSuccess
            } &&
            program.events.all { event ->
                val day =
                    event.assignedDay?.date?.id?.let { id -> days.firstOrNull { it.id == id } }
                event.startTimestamp == null ||
                    day == null ||
                    (event.startTimestamp >= day.start && event.startTimestamp < day.end)
            }

    private fun bilingual(de: String?, en: String?): Map<String, String> = buildMap {
        de?.takeIf { it.isNotEmpty() }?.let { put("de", it) }
        en?.takeIf { it.isNotEmpty() }?.let { put("en", it) }
    }

    private val artistKinds =
        listOf(
            ProgramGroup("1", bilingual("Bühnenmusik", "Stage music")),
            ProgramGroup("2", bilingual("Tanz", "Dance")),
            ProgramGroup("3", bilingual("Straßenmusik", "Street music")),
            ProgramGroup("4", bilingual("Sonstige", "Other")),
        )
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
