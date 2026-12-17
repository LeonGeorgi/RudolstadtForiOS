package de.leongeorgi.rudolstadt.interop

import de.leongeorgi.rudolstadt.festival.BrowseTaxonomyEntry
import de.leongeorgi.rudolstadt.festival.BundledSources
import de.leongeorgi.rudolstadt.festival.CachedFestivalProgram
import de.leongeorgi.rudolstadt.festival.FestivalProgram
import de.leongeorgi.rudolstadt.festival.ProgramExtras
import de.leongeorgi.rudolstadt.festival.ProgramModels
import de.leongeorgi.rudolstadt.festival.ProgramResult
import de.leongeorgi.rudolstadt.festival.RudolstadtPayload
import de.leongeorgi.rudolstadt.festival.RudolstadtPayloads
import de.leongeorgi.rudolstadt.festival.RudolstadtRecords
import de.leongeorgi.rudolstadt.festival.RudolstadtSource
import kotlinx.serialization.*
import kotlinx.serialization.json.*

/** Throwing boundary for serialized program sources and cache formats on Apple platforms. */
class CoreBridge {
    private val json = Json {
        ignoreUnknownKeys = true
        encodeDefaults = true
        allowSpecialFloatingPointValues = true
    }

    @Throws(Exception::class)
    fun convertArchive(sourceJSON: String, year: Int, fold: (String) -> String): ProgramResult {
        val result = BundledSources.archive(sourceJSON, year)
        return ProgramResult(result.program?.let { ProgramModels(fold).program(it) }, result.error)
    }

    @Throws(Exception::class)
    fun convertLudwigsburg(sourceJSON: String, fold: (String) -> String): ProgramResult {
        val result = BundledSources.ludwigsburg(sourceJSON)
        return ProgramResult(result.program?.let { ProgramModels(fold).program(it) }, result.error)
    }

    fun emptyProgramExtras(): ProgramExtras = ProgramExtras.empty()

    @Throws(Exception::class)
    fun decodeProgramExtras(sourceJSON: String): ProgramExtras = ProgramExtras.decode(sourceJSON)

    @Throws(Exception::class)
    fun decodeBrowseTaxonomy(sourceJSON: String): List<BrowseTaxonomyEntry> =
        json.decodeFromString(sourceJSON)

    @Throws(Exception::class)
    fun rudolstadtRecords(endpoint: String, sourceJSON: String): RudolstadtRecords =
        RudolstadtPayloads.records(endpoint, sourceJSON)

    @Throws(Exception::class)
    fun decodeRudolstadtPayload(sourceJSON: String): RudolstadtPayload =
        RudolstadtPayloads.decode(sourceJSON)

    fun assembleRudolstadtPayload(
        areas: RudolstadtRecords,
        artists: RudolstadtRecords,
        events: RudolstadtRecords,
        stages: RudolstadtRecords,
        tags: RudolstadtRecords,
    ): RudolstadtPayload = RudolstadtPayloads.assemble(areas, artists, events, stages, tags)

    @Throws(Exception::class)
    fun validateRudolstadtYear(payload: RudolstadtPayload, year: Int) {
        require(!RudolstadtPayloads.hasForeignEventDates(payload, year)) {
            "Program belongs to a different year"
        }
    }

    @Throws(Exception::class)
    fun programFromRudolstadtPayload(
        payload: RudolstadtPayload,
        extraData: ProgramExtras,
        year: Int,
        fold: (String) -> String,
    ): FestivalProgram =
        ProgramModels(fold).program(RudolstadtSource(year).convert(payload, extraData.root))

    @Throws(Exception::class)
    fun encodeProgram(program: FestivalProgram): String =
        json.encodeToString(CachedFestivalProgram.from(program))

    @Throws(Exception::class)
    fun decodeProgram(cacheJSON: String): FestivalProgram =
        json.decodeFromString<CachedFestivalProgram>(cacheJSON).program()
}
