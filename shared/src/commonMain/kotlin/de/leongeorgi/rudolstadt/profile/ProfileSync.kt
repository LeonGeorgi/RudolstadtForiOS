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
