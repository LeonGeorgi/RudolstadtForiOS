package de.leongeorgi.rudolstadt.discovery

import de.leongeorgi.rudolstadt.festival.ProgramArtist

/** Reusable artist lookup, group filtering and ordering; hosts supply Unicode folding/collation. */
class ProgramArtistIndex(artists: List<ProgramArtist>, fold: (String) -> String) {
    private data class Entry(val artist: ProgramArtist, val name: String)

    private val entries =
        artists.filterNot { it.hiddenFromArtistList }.map { Entry(it, fold(it.name)) }

    fun matching(
        favoritesOnly: Boolean,
        ratings: Map<String, Int>,
        search: String,
        groups: Map<String, String>,
        collation: TextCollation? = null,
    ): List<ProgramArtist> {
        val byID = ratings.mapNotNull { (id, value) -> id.toLongOrNull()?.let { it to value } }.toMap()
        fun Entry.rating() = byID[artist.artistID] ?: 0
        return entries
            .filter { entry ->
                (!favoritesOnly || entry.rating() > 0) &&
                    entry.name.contains(search) &&
                    groups.all { (group, selected) -> selected in entry.artist.groups[group].orEmpty() }
            }
            .sortedWith { a, b ->
                val name = collation?.compare(a.name, b.name) ?: a.name.compareTo(b.name)
                if (name == 0 && favoritesOnly) b.rating().compareTo(a.rating()) else name
            }
            .map { it.artist }
    }
}
