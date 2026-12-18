package de.leongeorgi.rudolstadt.profile

import de.leongeorgi.rudolstadt.festival.UserDataAccess
import de.leongeorgi.rudolstadt.festival.UserDataPolicy
import kotlinx.serialization.Serializable

@Serializable
data class ArtistPreference(val artistID: Long, val rating: Int, val iconName: String? = null)

@Serializable data class ArtistNote(val artistID: Long, val noteText: String)

@Serializable
data class PersonalProfile(
    val badgeName: String? = null,
    val badgeHue: Double = ProfileReducer.defaultHue,
    val savedEventIDs: List<Long> = emptyList(),
    val artistPreferences: List<ArtistPreference> = emptyList(),
    val artistNotes: List<ArtistNote> = emptyList(),
)

sealed class ProfileMutation(val key: String) {
    fun permitted(policy: UserDataPolicy, metadataAvailable: Boolean): Boolean =
        when (this) {
            is ToggleSavedEvent -> policy.savedEvents == UserDataAccess.EDITABLE
            is UpdateBadge -> !policy.isReadOnly
            is SetArtistRating, is SetArtistIcon ->
                metadataAvailable && policy.artistRatings == UserDataAccess.EDITABLE
            is SetArtistNote -> metadataAvailable && policy.artistNotes == UserDataAccess.EDITABLE
        }

    data class ToggleSavedEvent(val id: Long) : ProfileMutation("event:$id")

    data class UpdateBadge(val name: String, val hue: Double) : ProfileMutation("profile")

    data class SetArtistRating(val id: Long, val rating: Int) : ProfileMutation("rating:$id")

    data class SetArtistIcon(val id: Long, val iconName: String) : ProfileMutation("rating:$id")

    data class SetArtistNote(val id: Long, val text: String) : ProfileMutation("note:$id")
}

object ProfileReducer {
    fun normalize(profile: PersonalProfile): PersonalProfile =
        profile.copy(
            badgeName = normalizedName(profile.badgeName),
            badgeHue = resolvedHue(profile.badgeHue),
            savedEventIDs = profile.savedEventIDs.distinct().sorted(),
            artistPreferences =
                profile.artistPreferences
                    .associateBy { it.artistID }
                    .values
                    .sortedBy { it.artistID },
            artistNotes =
                profile.artistNotes.associateBy { it.artistID }.values.sortedBy { it.artistID },
        )

    fun apply(profile: PersonalProfile, mutation: ProfileMutation): PersonalProfile {
        val preferences = profile.artistPreferences.associateBy { it.artistID }.toMutableMap()
        val notes = profile.artistNotes.associateBy { it.artistID }.toMutableMap()
        val changed =
            when (mutation) {
                is ProfileMutation.ToggleSavedEvent ->
                    profile.copy(
                        savedEventIDs =
                            profile.savedEventIDs
                                .toMutableSet()
                                .apply { if (!remove(mutation.id)) add(mutation.id) }
                                .toList()
                    )
                is ProfileMutation.UpdateBadge ->
                    profile.copy(badgeName = mutation.name, badgeHue = resolvedHue(mutation.hue))
                is ProfileMutation.SetArtistRating -> {
                    if (mutation.rating == 0) preferences.remove(mutation.id)
                    else
                        preferences[mutation.id] =
                            ArtistPreference(
                                mutation.id,
                                mutation.rating,
                                if (mutation.rating > 0) null
                                else preferences[mutation.id]?.iconName,
                            )
                    profile.copy(artistPreferences = preferences.values.toList())
                }
                is ProfileMutation.SetArtistIcon ->
                    profile.copy(
                        artistPreferences =
                            (preferences +
                                    (mutation.id to
                                        ArtistPreference(mutation.id, -1, mutation.iconName)))
                                .values
                                .toList()
                    )
                is ProfileMutation.SetArtistNote -> {
                    val text = mutation.text.trim()
                    if (text.isEmpty()) notes.remove(mutation.id)
                    else notes[mutation.id] = ArtistNote(mutation.id, text)
                    profile.copy(artistNotes = notes.values.toList())
                }
            }
        return normalize(changed)
    }

    // Swift supplies grapheme-aware UI name truncation at its value boundary.
    fun normalizedName(value: String?): String? = value?.trim()?.takeIf { it.isNotEmpty() }

    const val defaultHue = 30.0

    fun resolvedHue(value: Double?): Double {
        if (value == null || !value.isFinite()) return defaultHue
        return ((value % 360.0) + 360.0) % 360.0
    }
}

data class SharedProfile(
    val profileID: String,
    val title: String,
    val ownerName: String?,
    val badgeName: String?,
    val badgeHue: Double,
    val year: Int,
    val saved: List<Long>,
    val preferences: List<ArtistPreference>,
) {
    fun saves(eventID: Long) = eventID in saved

    fun ratingFor(artistID: Long): ArtistPreference? {
        if (preferences.none { it.artistID == artistID && it.rating != 0 }) return null
        // For duplicate artist IDs the first preference supplies the displayed badge.
        return preferences.first { it.artistID == artistID }
    }

    fun ordered() = copy(saved = saved.sorted(), preferences = preferences.sortedBy { it.artistID })
}
