package de.leongeorgi.rudolstadt.festival

import kotlinx.serialization.Serializable

@Serializable
data class FestivalIdentity(val festivalID: String, val editionID: String) {
    val storageKey
        get() = encode(festivalID) + "/" + encode(editionID)

    private fun encode(value: String): String =
        value.encodeToByteArray().joinToString("") { byte ->
            val code = byte.toInt() and 255
            if (code in 48..57 || code in 65..90 || code in 97..122) code.toChar().toString()
            else "%" + code.toString(16).uppercase().padStart(2, '0')
        }
}

enum class EditionKind {
    REGULAR,
    ARCHIVE,
    EXPERIMENTAL,
}

enum class ProgramFormat {
    RUDOLSTADT_API,
    RUDOLSTADT_ARCHIVE,
    STREET_MUSIC,
}

class CuratedArtistFiles internal constructor(year: String) {
    val links = "${year}_artist_urls"
    val previews = "${year}_artist_preview_urls"
    val similarities = "${year}_artist_similarities"
}

enum class UserDataAccess {
    UNSUPPORTED,
    READ_ONLY,
    EDITABLE,
}

enum class NoticeSeverity {
    INFORMATION,
    WARNING,
}

data class UserDataPolicy(
    val savedEvents: UserDataAccess = UserDataAccess.EDITABLE,
    val artistRatings: UserDataAccess = UserDataAccess.EDITABLE,
    val artistNotes: UserDataAccess = UserDataAccess.EDITABLE,
) {
    val isReadOnly: Boolean
        get() = savedEvents != UserDataAccess.EDITABLE &&
            artistRatings != UserDataAccess.EDITABLE && artistNotes != UserDataAccess.EDITABLE
}

data class ProgramPresentation(val logo: String?, val accentColorHex: String?)

data class ProgramNotice(
    val noticeID: String,
    val severity: NoticeSeverity,
    val titles: Map<String, String>,
    val messages: Map<String, String>?,
    val noticeLinks: List<ProgramLink>,
)

data class FestivalDefinition(
    val festival: FestivalIdentity,
    val names: Map<String, String>,
    val editionKind: EditionKind,
    val programRules: ProgramRules,
    val links: List<ProgramLink>,
    val notices: List<ProgramNotice>,
    val userDataPolicy: UserDataPolicy = UserDataPolicy(),
    val editionTitles: Map<String, String> =
        mapOf("de" to festival.editionID, "en" to festival.editionID),
    val presentation: ProgramPresentation = ProgramPresentation(null, null),
    val rangeStart: Double? = null,
    val rangeEnd: Double? = null,
    val programFormat: ProgramFormat? = null,
) {
    val timeZoneID = programRules.zone
    val defaultLanguage = programRules.defaultLanguage
    val key = festival.storageKey
    val archive = editionKind == EditionKind.ARCHIVE
    val experimental = editionKind == EditionKind.EXPERIMENTAL
    val isRudolstadt = festival.festivalID == "rudolstadt"
    val live = programFormat == ProgramFormat.RUDOLSTADT_API
    val artistFiles = if (live) CuratedArtistFiles(festival.editionID) else null
    val programResources: List<String>
        get() {
            val year = festival.editionID
            return when (programFormat) {
                ProgramFormat.RUDOLSTADT_API -> listOf("${year}_rudolstadt_data")
                ProgramFormat.RUDOLSTADT_ARCHIVE ->
                    listOf("${year}_archive", "${year}_rudolstadt_data")
                ProgramFormat.STREET_MUSIC -> listOf("${festival.festivalID}_$year")
                null -> emptyList()
            }
        }

    val supportsFirebaseFriends = isRudolstadt
    val friendsEdition = "${festival.festivalID}-${festival.editionID}"
    val editable = userDataPolicy.savedEvents == UserDataAccess.EDITABLE
    val notesEditable = editable && userDataPolicy.artistNotes == UserDataAccess.EDITABLE

    companion object {
        val current by lazy {
            FestivalDefinitions.rudolstadt(FestivalDefinitions.currentYear, false)
        }
        val all by lazy {
            listOf(current) +
                FestivalDefinitions.archiveYears.map { FestivalDefinitions.rudolstadt(it, true) } +
                FestivalDefinitions.ludwigsburg
        }

        fun find(key: String) = all.firstOrNull { it.key == key } ?: current
    }
}

data class ProgramRules(
    val zone: String = "Europe/Berlin",
    val boundaryHour: Int,
    val earliestDate: String? = null,
    val defaultLanguage: String = "de",
    val includesAreas: Boolean,
    val includesAdmission: Boolean,
    val automaticPlanning: Boolean,
)

object FestivalDefinitions {
    const val currentYear = 2027
    val archiveYears = listOf(2026, 2025, 2024, 2023, 2022, 2019)

    fun rudolstadt(year: Int, archive: Boolean): FestivalDefinition =
        FestivalDefinition(
            FestivalIdentity("rudolstadt", year.toString()),
            mapOf("de" to "Rudolstadt", "en" to "Rudolstadt"),
            if (archive) EditionKind.ARCHIVE else EditionKind.REGULAR,
            ProgramRules(
                boundaryHour = 5,
                includesAreas = true,
                includesAdmission = true,
                automaticPlanning = !archive,
                earliestDate = if (year == 2023) "2023-07-06" else null,
            ),
            links =
                listOf(
                    ProgramLink(
                        "website",
                        mapOf("de" to "Offizielle Website", "en" to "Official website"),
                        "https://www.rudolstadt-festival.de",
                    ),
                    ProgramLink(
                        "official-app",
                        mapOf("de" to "Offizielle App", "en" to "Official app"),
                        "https://apps.apple.com/app/id534902145",
                    ),
                ),
            notices =
                if (archive)
                    warning("archive", "Archiv · Rudolstadt $year", "Archive · Rudolstadt $year")
                else emptyList(),
            programFormat =
                if (archive) ProgramFormat.RUDOLSTADT_ARCHIVE else ProgramFormat.RUDOLSTADT_API,
            userDataPolicy =
                UserDataPolicy(
                    artistNotes = if (archive) UserDataAccess.READ_ONLY else UserDataAccess.EDITABLE
                ),
        )

    val ludwigsburg =
        FestivalDefinition(
            FestivalIdentity("ludwigsburg", "2026"),
            mapOf(
                "de" to "Straßenmusikfestival Ludwigsburg",
                "en" to "Ludwigsburg Street Music Festival",
            ),
            EditionKind.EXPERIMENTAL,
            programFormat = ProgramFormat.STREET_MUSIC,
            programRules =
                ProgramRules(
                    boundaryHour = 0,
                    includesAreas = false,
                    includesAdmission = false,
                    automaticPlanning = false,
                ),
            links =
                listOf(
                    ProgramLink(
                        "website",
                        mapOf("de" to "Website", "en" to "Website"),
                        "https://strassenmusikfestival.de",
                    )
                ),
            notices =
                warning(
                    "experimental",
                    "Testfestival · Straßenmusikfestival Ludwigsburg 2026",
                    "Trial festival · Ludwigsburg Street Music Festival 2026",
                ),
        )

    private fun warning(id: String, de: String, en: String) =
        listOf(
            ProgramNotice(
                id,
                NoticeSeverity.WARNING,
                mapOf("de" to de, "en" to en),
                null,
                emptyList(),
            )
        )
}
