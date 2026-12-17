package de.leongeorgi.rudolstadt.festival

import kotlinx.datetime.atStartOfDayIn
import kotlinx.serialization.json.*

/** Source interpretation and loss accounting are identical on both platforms. */
class RudolstadtSource(private val year: Int, private val fold: (String) -> String) {
    private fun image(path: String): String {
        val value = "https://www.rudolstadt-festival.de/$path"
        return value.takeUnless { isPlaceholder(it.substringBefore('?')) }.orEmpty()
    }

    private fun ProgramBuilder.readArtist(
        record: JsonObject,
        extra: JsonObject,
        streetArtists: Set<Long>,
    ) {
        val id = record.long("id") ?: error("Missing artist id")
        if (record.string("name").isNullOrBlank()) return addMissingArtist(id)
        val type =
            when (record.string("category")) {
                "dancing" -> 2
                "concert" -> if (id in streetArtists) 3 else 1
                else -> 4
            }
        addArtist(
            id,
            decoded(record.string("name")).orEmpty(),
            type,
            hidden = record.bool("hide_artist") ?: false,
            countries = decoded(record.string("country")).orEmpty(),
            links = record.artistLinks(youtube = "video"),
            descriptionDE = decoded(record.string("description_de")).orEmpty(),
            descriptionEN = decoded(record.string("description_en")).orEmpty(),
            thumbnail = image(record.string("img_thumb").orEmpty()),
            image = image(record.string("img_full").orEmpty()),
            extra = extra.obj(record.string("name").orEmpty()),
        )
    }

    private fun ProgramBuilder.readPlace(record: JsonObject) {
        val id = record.long("id") ?: error("Missing place id")
        if (record.string("title").isNullOrBlank()) return addMissingPlace(id)
        val type =
            when (record.string("category")) {
                "cityticket" -> 2
                "comboticket" -> 1
                "information" -> 3
                else -> 4
            }
        addPlace(
            id,
            decoded(record.string("title")).orEmpty(),
            decoded(record.string("title_en") ?: record.string("title")).orEmpty(),
            decoded(record.string("description")),
            decoded(record.string("description_en")),
            record.int("map_number"),
            record.double("lat"),
            record.double("lon"),
            record.long("area") ?: 0,
            type,
        )
    }

    private fun ProgramBuilder.readEvent(record: JsonObject): ProgramOccurrence? {
        val id = record.long("id")?.takeIf { it > 0 } ?: return null
        val time = record.obj("start")
        val parsed =
            FestivalTime.apiTime(time.string("date").orEmpty(), time.string("timezone").orEmpty())
        val wrongYear = parsed != null && FestivalTime.local(parsed, "Europe/Berlin").year != year
        fun inYear(value: Double?) = value?.takeIf {
            FestivalTime.local(it, "Europe/Berlin").year == year
        }
        val day =
            if (wrongYear) null
            else
                inYear(
                    FestivalTime.parse(
                        record.string("day").orEmpty(),
                        "dd.MM.yyyy",
                        "Europe/Berlin",
                    )
                )
        val start =
            if (wrongYear) null
            else
                parsed
                    ?: inYear(
                        FestivalTime.parse(
                            "${record.string("day").orEmpty()} ${record.string("time").orEmpty()}",
                            "dd.MM.yyyy HH:mm",
                            "Europe/Berlin",
                        )
                    )
        return event(
            id,
            record.long("artist")?.takeIf { it > 0 } ?: -id,
            record.long("stage")?.takeIf { it > 0 } ?: -id,
            start,
            day,
            record.longs("tags"),
            allowMissingReferences = true,
        )
    }

    fun convert(payload: RudolstadtPayload, extra: JsonObject): FestivalProgram {
        val root = payload.root
        val omitted = payload.omittedRecordCount
        fun unique(key: String) = root.getValue(key).jsonArray.map { it.jsonObject }
        fun titles(record: JsonObject) = mapOf(
            "de" to decoded(record.string("title")).orEmpty(),
            "en" to decoded(record.string("title_en")).orEmpty(),
        )
        val areas = unique("areas").map { ProgramArea(it.long("id")!!, titles(it)) }
        val tagRecords = unique("tags")
        val eventRecords = unique("events")
        val tags = tagRecords.map { ProgramTag(it.long("id")!!.toString(), titles(it)) }
        val streetTags = tagRecords.filter { it.string("title") == "Straßenmusik" }
            .mapNotNull { it.long("id") }.toSet()
        val streetArtists = eventRecords.filter { it.longs("tags").any(streetTags::contains) }
            .mapNotNull { it.long("artist") }.toSet()
        val supplements = extra.obj("data")
        return with(ProgramBuilder(year, fold, areas, tags)) {
            unique("artists").forEach { readArtist(it, supplements, streetArtists) }
            unique("stages").forEach { readPlace(it) }
            program(eventRecords.mapNotNull { readEvent(it) }, omitted)
        }
    }
}

internal class ProgramBuilder(
    private val year: Int,
    private val fold: (String) -> String,
    private val areas: List<ProgramArea>,
    tags: List<ProgramTag> = emptyList(),
    private val sitePlan: SitePlan? = null,
) {
    private val countryParser = CountryParser(fold)
    private val artists = mutableMapOf<Long, ProgramArtist>()
    private val places = mutableMapOf<Long, ProgramPlace>()
    private val tagsByID = tags.associateBy { it.tagID }
    private val locationsByStage = sitePlan?.locations?.associateBy { it.stageID }
    private val areasByID = areas.associateBy { it.areaID }

    fun addArtist(
        id: Long,
        name: String,
        type: Int,
        hidden: Boolean = false,
        countries: String = "",
        links: List<ProgramLink> = emptyList(),
        descriptionDE: String? = null,
        descriptionEN: String? = null,
        thumbnail: String = "",
        image: String = "",
        isMetadataAvailable: Boolean = true,
        extra: JsonObject = JsonObject(emptyMap()),
        countryCodes: List<String>? = null,
    ) {
        val de = extra.obj("de")
        val en = extra.obj("en")
        artists[id] = ProgramArtist(
            id,
            name,
            hidden,
            ProgramArtistDetails(
                ProgramContent(bilingual(descriptionDE, descriptionEN), true),
                thumbnail,
                image,
                countryCodes ?: countryParser.parse(countries).distinct(),
                links,
                bilingual(countries, countries),
                mapOf("de" to de.strings("tags"), "en" to en.strings("tags")),
            ),
            mapOf(
                "artist-kind" to listOf(type.toString()),
                "genre" to extra.strings("browse_genres").distinct(),
            ),
            bilingual(de.string("summary"), en.string("summary")).map { (language, text) ->
                ProgramSummary(text, language, true)
            },
            isMetadataAvailable = isMetadataAvailable,
            fallbackCountryFlags =
                if (en["countries"] is JsonArray) en.strings("countries") else de.strings("countries"),
        )
    }

    fun addMissingArtist(id: Long) {
        addArtist(id, "", 4, hidden = true, isMetadataAvailable = false)
    }

    fun addMissingPlace(id: Long) {
        places[id] = ProgramPlace(
            "n:$id",
            bilingual("Bühne unbekannt", "Stage unknown"),
            ProgramContent(emptyMap()),
            area = ProgramArea(0, bilingual("Bereich unbekannt", "Area unknown")),
            isMetadataAvailable = false,
        )
    }

    fun addPlace(
        id: Long,
        de: String,
        en: String,
        descriptionDE: String? = null,
        descriptionEN: String? = null,
        number: Int? = null,
        latitude: Double? = null,
        longitude: Double? = null,
        area: Long,
        type: Int,
    ) {
        val location = locationsByStage?.get(id)
        places[id] = ProgramPlace(
            "n:$id",
            bilingual(de, en),
            ProgramContent(bilingual(location?.noteDE ?: descriptionDE, location?.noteEN ?: descriptionEN)),
            location?.coordinate?.latitude ?: latitude ?: Double.NaN,
            location?.coordinate?.longitude ?: longitude ?: Double.NaN,
            areasByID[area] ?: ProgramArea(area, bilingual("Sonstige Orte", "Other locations")),
            type,
            locationIsApproximate = location?.coordinate?.isApproximate ?: false,
            stageCode = location?.reference ?: number?.toString(),
        )
    }

    fun event(
        id: Long,
        artist: Long,
        stage: Long,
        start: Double? = null,
        knownDate: Double? = null,
        tags: List<Long> = emptyList(),
        duration: Int? = null,
        allowMissingReferences: Boolean = false,
    ): ProgramOccurrence {
        if (allowMissingReferences) {
            if (artist !in artists) addMissingArtist(artist)
            if (stage !in places) addMissingPlace(stage)
        }
        return ProgramOccurrence(
            id,
            start,
            start?.let {
                FestivalTime.local(it, "Europe/Berlin")
                    .date
                    .atStartOfDayIn(FestivalTime.timeZone("Europe/Berlin"))
                    .epochSeconds
                    .toDouble()
            } ?: knownDate,
            requireNotNull(places[stage]),
            requireNotNull(artists[artist]),
            tags.mapNotNull { tagID ->
                val tag = tagsByID[tagID.toString()]
                if (allowMissingReferences) tag else requireNotNull(tag)
            },
            duration?.let { EventDuration(it, false) },
        )
    }

    fun program(events: List<ProgramOccurrence>, omittedRecordCount: Int = 0) =
        FestivalProgram(
            artists.values.sortedWith(compareBy<ProgramArtist> { fold(it.name) }.thenBy { it.artistID }),
            areas,
            places.values.toList(),
            events,
            omittedRecordCount,
            year,
            sitePlan,
        )

    private fun bilingual(de: String?, en: String?): Map<String, String> = buildMap {
        de?.let { put("de", it) }
        en?.let { put("en", it) }
    }
}

internal fun decoded(value: String?) = value?.let(TextFormatting::decodeCharacterReferences)

internal fun isPlaceholder(url: String): Boolean =
    when (url.substringAfterLast('/').lowercase()) {
        "aaaplatzhalter-jj406147npwtqwg.jpg", "aaaplatzhalter-eev4gvb1gk8384g.jpg" -> true
        else -> false
    }

internal fun JsonObject.artistLinks(website: String = "website", youtube: String = "youtube") =
    buildList {
        fun link(id: String, key: String = id, prefix: String = "") {
            val value = string(key)?.takeIf { it.isNotEmpty() } ?: return
            val url = if (value.contains("http")) value else prefix + value
            add(ProgramLink(id, mapOf("en" to id), url))
        }
        link("website", website)
        link("facebook", prefix = "https://www.facebook.com/")
        link("youtube", youtube, "https://www.youtube.com/watch?v=")
        link("instagram")
    }

internal fun JsonObject.string(key: String): String? =
    (this[key] as? JsonPrimitive)?.takeIf { it.isString }?.content

internal fun JsonObject.int(key: String): Int? =
    (this[key] as? JsonPrimitive)?.takeIf { !it.isString }?.intOrNull

internal fun JsonObject.double(key: String): Double? =
    (this[key] as? JsonPrimitive)?.takeIf { !it.isString }?.doubleOrNull

internal fun JsonObject.bool(key: String): Boolean? =
    (this[key] as? JsonPrimitive)?.takeIf { !it.isString }?.booleanOrNull

internal fun JsonObject.obj(key: String): JsonObject =
    this[key] as? JsonObject ?: JsonObject(emptyMap())

internal fun JsonObject.strings(key: String): List<String> =
    (this[key] as? JsonArray).orEmpty().mapNotNull {
        (it as? JsonPrimitive)?.takeIf { it.isString }?.content
    }

internal fun JsonObject.long(key: String): Long? =
    (this[key] as? JsonPrimitive)?.takeIf { !it.isString }?.longOrNull

internal fun JsonObject.longs(key: String): List<Long> =
    (this[key] as? JsonArray).orEmpty().mapNotNull {
        (it as? JsonPrimitive)?.takeIf { !it.isString }?.longOrNull
    }
