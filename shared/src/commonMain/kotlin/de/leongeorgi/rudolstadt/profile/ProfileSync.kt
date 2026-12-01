package de.leongeorgi.rudolstadt.profile

import kotlinx.serialization.Serializable

@Serializable
data class ProfileRecordValue(
    val kind: String,
    val id: Long,
    val isSaved: Boolean = false,
    val rating: Int = 0,
    val iconName: String? = null,
    val noteText: String = "",
) {
    val key
        get() = "$kind:$id"

    val isDeleted
        get() =
            when (kind) {
                "event" -> !isSaved
                "rating" -> rating == 0
                "note" -> noteText.isEmpty()
                else -> false
            }

    val legacyContent
        get() =
            when (kind) {
                "event" -> "event:$isSaved"
                "rating" -> "rating:$rating:${iconName.orEmpty()}"
                "note" -> "note:$noteText"
                else -> error("Invalid profile record")
            }

    fun apply(profile: PersonalProfile): PersonalProfile =
        ProfileReducer.normalize(
            when (kind) {
                "event" ->
                    profile.copy(
                        savedEventIDs =
                            profile.savedEventIDs.filter { it != id } +
                                if (isSaved) listOf(id) else emptyList()
                    )
                "rating" ->
                    profile.copy(
                        artistPreferences =
                            profile.artistPreferences.filter { it.artistID != id } +
                                if (!isDeleted) listOf(ArtistPreference(id, rating, iconName))
                                else emptyList()
                    )
                "note" ->
                    profile.copy(
                        artistNotes =
                            profile.artistNotes.filter { it.artistID != id } +
                                if (!isDeleted) listOf(ArtistNote(id, noteText)) else emptyList()
                    )
                else -> error("Invalid profile record")
            }
        )
}

@Serializable
data class ProfileVersion(val modifiedAt: Double, val changeID: String) :
    Comparable<ProfileVersion> {
    override fun compareTo(other: ProfileVersion): Int =
        modifiedAt.compareTo(other.modifiedAt).takeIf { it != 0 }
            ?: changeID.compareTo(other.changeID)
}

@Serializable
data class ProfileRecordChange(
    val key: String,
    val value: ProfileRecordValue,
    val version: ProfileVersion,
)
