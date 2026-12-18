package de.leongeorgi.rudolstadt.festival

import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.*

class BundledSources(private val fold: (String) -> String) {
    private val json = Json { ignoreUnknownKeys = true }

    private fun optional(value: String?) = value?.takeIf { it.isNotEmpty() }

    private fun records(root: JsonObject, key: String): List<JsonObject> {
        val values =
            (root[key] as? JsonArray)?.map { it.jsonObject }
                ?: throw IllegalArgumentException("Missing $key")
        val ids = values.map { requireNotNull(it.long("id")) }
        require(ids.all { it > 0 } && ids.toSet().size == ids.size)
        return values
    }

    @Throws(Exception::class)
    fun decode(edition: FestivalDefinition, source: String): ProgramResult =
        when (edition.programFormat) {
            ProgramFormat.RUDOLSTADT_ARCHIVE -> archive(source, edition.festival.editionID.toInt())
            ProgramFormat.STREET_MUSIC -> streetMusic(source, edition)
            ProgramFormat.RUDOLSTADT_API,
            null -> ProgramResult(error = "invalidData")
        }

    internal fun archive(source: String, year: Int): ProgramResult =
        try {
            val root = Json.parseToJsonElement(source).jsonObject
            if ("schemaVersion" !in root) archiveBackup(root, year)
            else if (root.int("schemaVersion") != 1) ProgramResult(error = "unsupportedSchema")
            else if (root.int("year") != year) ProgramResult(error = "wrongYear")
            else {
                fun titles(record: JsonObject) = mapOf(
                    "de" to decoded(record.string("de")).orEmpty(),
                    "en" to decoded(record.string("en")).orEmpty(),
                )
                val areas = records(root, "areas").map { ProgramArea(it.long("id")!!, titles(it)) }
                val tags = records(root, "tags").map { ProgramTag(it.long("id")!!.toString(), titles(it)) }
                fun image(record: JsonObject, key: String, kind: String): String {
                    val value =
                        record.string(key)?.let { path ->
                            if (path.isEmpty()) ""
                            else {
                                require(path.startsWith("/assets/images/"))
                                "https://www.rudolstadt-festival.de$path"
                            }
                        }
                            ?: record.string("image").orEmpty().let {
                                if (it.isEmpty()) ""
                                else
                                    "https://www.rudolstadt-festival.de/data/$year/images/$kind/$it"
                            }
                    return value.takeUnless(::isPlaceholder).orEmpty()
                }
                val builder = ProgramBuilder(year, fold, areas, tags)
                val artists = records(root, "artists")
                require(artists.isNotEmpty())
                artists.forEach {
                    val type = requireNotNull(it.int("type"))
                    require(type in 1..4 && !it.string("name").isNullOrEmpty())
                    builder.addArtist(
                        it.long("id")!!,
                        decoded(it.string("name")).orEmpty(),
                        type,
                        hidden = it.bool("hidden") ?: false,
                        countries = decoded(it.string("countries")).orEmpty(),
                        links = it.artistLinks(),
                        descriptionDE = optional(decoded(it.string("de"))),
                        descriptionEN = optional(decoded(it.string("en"))),
                        thumbnail = image(it, "thumbURL", "thumbs"),
                        image = image(it, "fullURL", "full"),
                    )
                }
                records(root, "stages").forEach {
                    val area = requireNotNull(it.long("area"))
                    require(areas.any { it.areaID == area })
                    builder.addPlace(
                        it.long("id")!!,
                        decoded(it.string("de")).orEmpty(),
                        decoded(it.string("en")).orEmpty(),
                        optional(decoded(it.string("descriptionDE"))),
                        optional(decoded(it.string("descriptionEN"))),
                        it.int("number"),
                        it.double("latitude"),
                        it.double("longitude"),
                        area,
                        it.int("type")?.takeIf { it in 1..4 } ?: 4,
                    )
                }
                val events =
                    records(root, "events").map { record ->
                        val id = record.long("id")!!
                        val artist = requireNotNull(record.long("artist"))
                        val stage = requireNotNull(record.long("stage"))
                        val day =
                            "$year-07-${requireNotNull(record.int("day")).toString().padStart(2, '0')}"
                        val date =
                            requireNotNull(FestivalTime.parse(day, "yyyy-MM-dd", "Europe/Berlin"))
                        val start =
                            requireNotNull(
                                FestivalTime.parse(
                                    "$day ${record.string("time").orEmpty()}",
                                    "yyyy-MM-dd HH:mm",
                                    "Europe/Berlin",
                                )
                            )
                        builder.event(id, artist, stage, start, date, record.longs("tags"))
                    }
                require(events.isNotEmpty())
                ProgramResult(builder.program(events))
            }
        } catch (_: IllegalArgumentException) {
            ProgramResult(error = "invalidData")
        }

    private fun archiveBackup(root: JsonObject, year: Int): ProgramResult {
        listOf("artists", "areas", "stages", "events", "tags").forEach { records(root, it) }
        val payload = RudolstadtPayloads.decode(root)
        if (RudolstadtPayloads.hasForeignEventDates(payload, year))
            return ProgramResult(error = "wrongYear")
        val program = RudolstadtSource(year, fold).convert(payload, JsonObject(emptyMap()))
        require(
            program.omittedRecordCount == 0 &&
                program.artists.isNotEmpty() &&
                program.events.isNotEmpty()
        )
        require(program.events.all { it.startTimestamp != null })
        return ProgramResult(program)
    }

    private fun streetMusic(source: String, edition: FestivalDefinition): ProgramResult =
        try {
            val year = edition.festival.editionID.toInt()
            val root = Json.parseToJsonElement(source).jsonObject
            require(
                root.int("schemaVersion") == 1 &&
                    root.string("festivalID") == "${edition.festival.festivalID}-$year" &&
                    root.int("year") == year &&
                    root.string("timeZone") == edition.timeZoneID &&
                    (root.int("omittedRecordCount") ?: -1) >= 0
            )
            val stages = records(root, "stages")
            val stageIDs = stages.map { it.long("id")!! }.toSet()
            val plan = json.decodeFromString<SitePlan>(root.getValue("sitePlan").toString())
            require(
                plan.valid(stageIDs) && plan.locations.mapNotNull { it.stageID }.toSet() == stageIDs
            )
            val areas =
                listOf(ProgramArea(1, mapOf("de" to "Festivalgelände", "en" to "Festival grounds")))
            val builder = ProgramBuilder(year, fold, areas, sitePlan = plan)
            records(root, "artists").forEach {
                require(!it.string("name").isNullOrEmpty())
                builder.addArtist(
                    it.long("id")!!,
                    it.string("name")!!,
                    3,
                    countries = it.string("countries").orEmpty(),
                    links = it.artistLinks(website = "sourceURL"),
                    descriptionDE = optional(it.string("descriptionDE")),
                    thumbnail = it.string("imageURL").orEmpty(),
                    image = it.string("imageURL").orEmpty(),
                    countryCodes = it.strings("countryCodes"),
                )
            }
            stages.forEach {
                require(!it.string("name").isNullOrEmpty())
                builder.addPlace(
                    it.long("id")!!,
                    it.string("name")!!,
                    it.string("name")!!,
                    area = 1,
                    type = 1,
                )
            }
            val events =
                records(root, "events").map {
                    val artist = requireNotNull(it.long("artist"))
                    val stage = requireNotNull(it.long("stage"))
                    val duration = requireNotNull(it.int("durationMinutes"))
                    val start =
                        requireNotNull(
                            FestivalTime.parse(
                                it.string("start").orEmpty(),
                                "yyyy-MM-dd'T'HH:mm",
                                edition.timeZoneID,
                            )
                        )
                    require(
                        duration in 1..1440 &&
                            FestivalTime.local(start, edition.timeZoneID).year == year
                    )
                    builder.event(it.long("id")!!, artist, stage, start, duration = duration)
                }
            require(events.isNotEmpty())
            ProgramResult(builder.program(events, root.int("omittedRecordCount")!!))
        } catch (_: IllegalArgumentException) {
            ProgramResult(error = "invalidData")
        }
}
