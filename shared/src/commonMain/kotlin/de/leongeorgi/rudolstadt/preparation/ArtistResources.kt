package de.leongeorgi.rudolstadt.preparation

import de.leongeorgi.rudolstadt.discovery.CuratedArtistLinks
import de.leongeorgi.rudolstadt.discovery.ProgramSimilarityCatalog
import de.leongeorgi.rudolstadt.festival.*

class ArtistResources(
    val similarities: ProgramSimilarityCatalog?,
    private val musicLinks: Map<String, CuratedArtistLinks>,
    private val taxonomy: List<ProgramGroup>,
    private val normalizeLinkKey: (String) -> String,
    private val resolveURL: (String, Boolean) -> String?,
) {
    internal fun prepare(artists: List<ProgramArtist>, language: String) =
        artists.map { it.copy(content = content(it), defaultLanguage = language) }

    private fun content(artist: ProgramArtist): ProgramArtistDetails {
        val music = musicLinks[artist.name] ?: musicLinks[normalizeLinkKey(artist.name)]
            ?: return artist.content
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
        return artist.content.copy(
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

    internal fun groupings(): List<ProgramGrouping> = buildList {
        add(ProgramGrouping("artist-kind", bilingual("Künstlerarten", "Artist types"), artistKinds))
        if (taxonomy.isNotEmpty()) add(ProgramGrouping("genre", bilingual("Genres", "Genres"), taxonomy))
    }

    private val artistKinds =
        listOf(
            ProgramGroup("1", bilingual("Bühnenmusik", "Stage music")),
            ProgramGroup("2", bilingual("Tanz", "Dance")),
            ProgramGroup("3", bilingual("Straßenmusik", "Street music")),
            ProgramGroup("4", bilingual("Sonstige", "Other")),
        )
}
