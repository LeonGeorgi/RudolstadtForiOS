package de.leongeorgi.rudolstadt

import java.io.File
import kotlin.test.Test
import kotlin.test.assertTrue

class FestivalBoundaryTests {
    @Test
    fun festivalModelsRemainIndependentOfTheirConsumers() {
        val root = File("src/commonMain/kotlin/de/leongeorgi/rudolstadt/festival")
        val sources = root.walkTopDown().filter { it.extension == "kt" }.toList()
        assertTrue(sources.isNotEmpty(), "Missing festival sources in $root")
        val dependencies = sources.flatMap { file ->
            file.readLines()
                .map { it.trim() }
                .filter { it.startsWith("import de.leongeorgi.rudolstadt.") }
                .filterNot { it.startsWith("import de.leongeorgi.rudolstadt.festival.") }
                .map { "${file.name}: $it" }
        }
        assertTrue(dependencies.isEmpty(), dependencies.joinToString("\n"))
    }
}
