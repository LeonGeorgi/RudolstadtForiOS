package de.leongeorgi.rudolstadt.interop

import de.leongeorgi.rudolstadt.discovery.ArtistPublicLink
import de.leongeorgi.rudolstadt.discovery.CountryParser
import de.leongeorgi.rudolstadt.discovery.CuratedArtistLinks
import de.leongeorgi.rudolstadt.discovery.CuratedLinks
import de.leongeorgi.rudolstadt.discovery.Discovery
import de.leongeorgi.rudolstadt.discovery.DiscoveryRequest
import de.leongeorgi.rudolstadt.discovery.FriendRecommendation
import de.leongeorgi.rudolstadt.discovery.TextCollation
import de.leongeorgi.rudolstadt.discovery.TextFormatting
import de.leongeorgi.rudolstadt.discovery.TextSearch
import de.leongeorgi.rudolstadt.festival.BrowseTaxonomyEntry
import de.leongeorgi.rudolstadt.festival.BundledSources
import de.leongeorgi.rudolstadt.festival.CachedFestivalProgram
import de.leongeorgi.rudolstadt.festival.DurationResolver
import de.leongeorgi.rudolstadt.festival.EventDuration
import de.leongeorgi.rudolstadt.festival.FestivalDefinition
import de.leongeorgi.rudolstadt.festival.FestivalDefinitions
import de.leongeorgi.rudolstadt.festival.FestivalProgram
import de.leongeorgi.rudolstadt.festival.FestivalTime
import de.leongeorgi.rudolstadt.festival.MapGeometry
import de.leongeorgi.rudolstadt.festival.MapValidation
import de.leongeorgi.rudolstadt.festival.PlanBackground
import de.leongeorgi.rudolstadt.festival.ProgramEvent
import de.leongeorgi.rudolstadt.festival.ProgramExtras
import de.leongeorgi.rudolstadt.festival.ProgramModels
import de.leongeorgi.rudolstadt.festival.ProgramResult
import de.leongeorgi.rudolstadt.festival.RudolstadtPayload
import de.leongeorgi.rudolstadt.festival.RudolstadtPayloads
import de.leongeorgi.rudolstadt.festival.RudolstadtRecords
import de.leongeorgi.rudolstadt.festival.RudolstadtSource
import de.leongeorgi.rudolstadt.planning.PlaceLocation
import de.leongeorgi.rudolstadt.planning.Transfer
import de.leongeorgi.rudolstadt.planning.TransferEstimator
import de.leongeorgi.rudolstadt.planning.TransferPolicy
import de.leongeorgi.rudolstadt.planning.WalkingDistanceMatrix
import kotlinx.serialization.*
import kotlinx.serialization.json.*

/** Typed domain facade. Serialized source formats have an explicit throwing boundary. */
class CoreBridge {
    private val json = Json {
        ignoreUnknownKeys = true
        encodeDefaults = true
        allowSpecialFloatingPointValues = true
    }

    fun validPlanBackground(name: String, width: Double, height: Double): Boolean =
        PlanBackground(name, width, height, "").isValid

    fun validPlanPoint(x: Double, y: Double): Boolean =
        x.isFinite() && y.isFinite() && x in 0.0..1.0 && y in 0.0..1.0

    fun currentYear(): Int = FestivalDefinitions.currentYear

    fun archiveYears(): List<Int> = FestivalDefinitions.archiveYears

    fun rudolstadtDefinition(year: Int, archive: Boolean): FestivalDefinition =
        FestivalDefinitions.rudolstadt(year, archive)

    fun ludwigsburgDefinition(): FestivalDefinition = FestivalDefinitions.ludwigsburg

    fun search(fields: List<String>, term: String, requireAllTerms: Boolean): Boolean =
        if (requireAllTerms) TextSearch.all(fields, term) else TextSearch.any(fields, term)

    fun normalizeMention(value: String): String = TextSearch.normalizedMention(value)

    fun firstMention(text: String, candidate: String): Int? =
        TextSearch.firstMention(text, candidate)

    fun curatedLinks(
        contents: String,
        previewContents: String?,
        normalize: (String) -> String,
    ): Map<String, CuratedArtistLinks> = CuratedLinks.parse(contents, previewContents, normalize)

    fun parseArtistLink(value: String): ArtistPublicLink? = ArtistPublicLink.parse(value)

    fun usableCoordinates(latitude: Double, longitude: Double): Boolean =
        PlaceLocation("", latitude, longitude).hasCoordinates

    fun validMaps(maps: List<MapGeometry>, defaultID: String, places: Set<String>): Boolean =
        MapValidation.valid(maps, defaultID, places)

    fun countryTable(name: String): Map<String, String> = CountryParser.table(name)

    fun countryCodes(
        value: String,
        preservingUKNations: Boolean,
        fold: (String) -> String,
    ): List<String> = CountryParser(fold).parse(value, preservingUKNations)

    fun alpha2CountryCode(value: String): String? = CountryParser.alpha2(value)

    fun countryFlag(value: String): String? = CountryParser.flag(value)

    fun artistOverview(request: DiscoveryRequest, collation: TextCollation): List<Long> =
        Discovery.artistOverview(
            request.artists,
            request.favoritesOnly,
            request.ratings,
            request.search,
            collation,
        )

    fun friends(request: DiscoveryRequest, collation: TextCollation): List<FriendRecommendation> =
        Discovery.friendRecommendations(
            request.profiles,
            request.artists,
            request.events,
            request.excluded,
            collation,
        )

    fun excludedArtists(request: DiscoveryRequest): Set<Long> =
        Discovery.excludedArtists(request.savedEventIDs, request.ratings, request.events)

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

    fun durations(events: List<ProgramEvent>): List<ResolvedDuration> =
        DurationResolver.resolve(events).map { ResolvedDuration(it.key, it.value) }

    fun airDistance(first: PlaceLocation, second: PlaceLocation): Double? =
        first.airDistance(second)

    fun resolveText(
        values: Map<String, String>,
        requested: String,
        defaultLanguage: String?,
    ): String =
        de.leongeorgi.rudolstadt.discovery.LocalizedContent.resolve(
            values,
            requested,
            defaultLanguage,
        )

    fun parseDate(value: String, pattern: String, zone: String): Double? =
        FestivalTime.parse(value, pattern, zone)

    fun currentDay(days: List<Int>, now: Double, year: Int, month: Int): Int? =
        FestivalTime.currentDay(days, now, year, month)

    fun formatText(value: String): String = TextFormatting.formatText(value)

    fun decodeCharacterReferences(value: String): String =
        TextFormatting.decodeCharacterReferences(value)
}

class WalkingEngine(
    locations: List<PlaceLocation>,
    matrix: Map<String, Map<String, Double>>,
    policy: TransferPolicy,
) {
    private val estimator = TransferEstimator(locations, WalkingDistanceMatrix(matrix), policy)

    fun estimate(from: String, to: String): Transfer? = estimator.estimate(from, to)
}

// NSDictionary copies numeric keys as NSNumber, losing Kotlin's boxed subclass.
// Entry values keep primitive IDs typed across the Objective-C boundary.
data class ResolvedDuration(val eventID: Long, val duration: EventDuration)
