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

data class FestivalSelectionState(val identity: FestivalIdentity)

class FestivalSelectionViewModel(
    private val registered: Set<FestivalIdentity>,
    private val defaultIdentity: FestivalIdentity,
    preferred: FestivalIdentity?,
    legacy: FestivalIdentity?,
    legacyYear: FestivalIdentity?,
    legacyPresent: Boolean,
) {
    private val cell =
        StateCell(
            FestivalSelectionState(
                preferred?.takeIf { it in registered }
                    ?: (if (legacyPresent) legacy?.takeIf { it in registered }
                    else legacyYear?.takeIf { it in registered })
                    ?: defaultIdentity
            )
        )
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (FestivalSelectionState) -> Unit) = cell.observe(observer)

    fun select(identity: FestivalIdentity) {
        cell.set(FestivalSelectionState(if (identity in registered) identity else defaultIdentity))
    }
}
