package de.leongeorgi.rudolstadt

import de.leongeorgi.rudolstadt.festival.BundledSources
import de.leongeorgi.rudolstadt.festival.CountryParser
import de.leongeorgi.rudolstadt.festival.FestivalDefinition
import de.leongeorgi.rudolstadt.festival.FestivalDefinitions
import de.leongeorgi.rudolstadt.festival.FestivalIdentity
import de.leongeorgi.rudolstadt.festival.RudolstadtPayloads
import de.leongeorgi.rudolstadt.festival.RudolstadtSource
import java.text.Normalizer
import kotlin.test.*
import kotlinx.serialization.json.*

class BundledProgramTests {
    private val sources = BundledSources { it.lowercase() }

    private fun resource(name: String): String =
        requireNotNull(javaClass.getResourceAsStream("/$name")).bufferedReader().use {
            it.readText()
        }

    @Test
    fun everyArchiveLoadsWithoutLosingEntities() {
        FestivalDefinitions.archiveYears.forEach { year ->
            val source =
                javaClass
                    .getResourceAsStream("/FestivalBackup/${year}_archive.json")
                    ?.bufferedReader()
                    ?.use { it.readText() }
                    ?: resource("FestivalBackup/${year}_rudolstadt_data.json")
            val expected = Json.parseToJsonElement(source).jsonObject
            val result = sources.decode(FestivalDefinitions.rudolstadt(year, true), source)
            assertNull(result.error, "Archive $year")
            val program = assertNotNull(result.program)
            assertEquals(expected.getValue("events").jsonArray.size, program.events.size)
            assertEquals(expected.getValue("artists").jsonArray.size, program.artists.size)
            assertTrue(program.events.all { it.startTimestamp != null })
        }
    }

    @Test
    fun currentEditionAndThePreviousBackupRemainSeparate() {
        assertEquals(2027, FestivalDefinitions.currentYear)
        assertEquals(2026, FestivalDefinitions.archiveYears.first())
        val source = resource("FestivalBackup/2026_rudolstadt_data.json")
        val program = assertNotNull(sources.archive(source, 2026).program)
        assertEquals(2026, program.year)
        assertEquals(310, program.events.size)
        assertEquals(153, program.artists.size)
        assertEquals(35, program.places.size)
        assertTrue(program.artists.all { it.summaries.isEmpty() })
        assertEquals("wrongYear", sources.archive(source, 2027).error)
        assertEquals("invalidData", sources.archive("{}", 2026).error)
    }

    @Test
    fun ludwigsburgRetainsStable64BitEventIDsAndPublishedDurations() {
        val result =
            sources.decode(
                FestivalDefinitions.ludwigsburg,
                resource("FestivalBackup/ludwigsburg_2026.json"),
            )
        assertNull(result.error)
        val program = assertNotNull(result.program)
        assertEquals(37, program.artists.size)
        assertEquals(219, program.events.size)
        assertTrue(program.events.any { it.eventID > Int.MAX_VALUE })
        assertTrue(program.events.all { (it.confirmedDuration?.minutes ?: 0) > 0 })
        assertEquals(136107827955517L, program.events.first().eventID)
    }

    @Test
    fun curatedArtistFilesBelongToTheLiveEditionOnly() {
        val files = assertNotNull(FestivalDefinition.current.artistFiles)
        assertEquals("2027_artist_urls", files.links)
        assertEquals("2027_artist_preview_urls", files.previews)
        assertEquals("2027_artist_similarities", files.similarities)
        FestivalDefinition.all.filterNot { it.live }.forEach { assertNull(it.artistFiles) }
    }

    @Test
    fun sourceSelectionAndValidationFollowTheRegisteredFestival() {
        val original = FestivalDefinitions.ludwigsburg
        val other = original.copy(festival = FestivalIdentity("another", "2026"))
        val source = resource("FestivalBackup/ludwigsburg_2026.json")
        assertEquals(listOf("another_2026"), other.programResources)
        assertEquals("invalidData", sources.decode(other, source).error)
        assertNotNull(
            sources.decode(other, source.replace("ludwigsburg-2026", "another-2026")).program
        )
        val custom = other.copy(programFormat = null)
        assertTrue(custom.programResources.isEmpty())
        assertNull(sources.decode(custom, source).program)
        assertEquals(listOf("2027_rudolstadt_data"), FestivalDefinition.current.programResources)
        assertEquals(
            listOf("2026_archive", "2026_rudolstadt_data"),
            FestivalDefinition.all.first { it.archive }.programResources,
        )
    }

    @Test
    fun apiBackupKeepsReferencesAndLossAccounting() {
        val source =
            Json.parseToJsonElement(resource("FestivalBackup/2026_rudolstadt_data.json")).jsonObject
        val extra = Json.parseToJsonElement(resource("extra_data.json")).jsonObject
        val program = RudolstadtSource(2026) { it.lowercase() }.convert(RudolstadtPayloads.decode(source), extra)
        assertTrue(program.events.isNotEmpty())
        assertTrue(
            program.events.all { event ->
                program.artists.any { it === event.artist } &&
                    program.places.any { it === event.stage }
            }
        )
        assertTrue(program.omittedRecordCount >= 0)
    }

    @Test
    fun countryParserRetainsFestivalAliasesAndUKNations() {
        val parser = CountryParser {
            Normalizer.normalize(it, Normalizer.Form.NFKD).replace(Regex("\\p{M}+"), "").lowercase()
        }
        assertEquals(listOf("DEU", "USA"), parser.parse("Deutschland / USA"))
        assertEquals(
            listOf("ENG", "SCO"),
            parser.parse("England / Scotland", preservingUKNations = true),
        )
        assertEquals("🇺🇸", CountryParser.flag("USA"))
    }
}
