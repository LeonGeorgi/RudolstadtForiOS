package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.festival.FestivalIdentity

class FestivalEditionOptions(identities: List<FestivalIdentity>) {
    private val byFestival = identities.groupBy { it.festivalID }
    val festivals = byFestival.values.map { it.first() }

    fun editions(festivalID: String): List<FestivalIdentity> = byFestival[festivalID].orEmpty()

    fun selectingFestival(festivalID: String, currentEditionID: String): FestivalIdentity? {
        val editions = editions(festivalID)
        // Catalogs register the default edition first for each festival.
        return editions.firstOrNull { it.editionID == currentEditionID } ?: editions.firstOrNull()
    }
}
