package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.profile.*
import de.leongeorgi.rudolstadt.state.StateCell

class ProfileViewModel(
    private val savedEditable: Boolean,
    private val ratingsEditable: Boolean,
    private val notesEditable: Boolean,
    private val readOnly: Boolean,
) {
    private val cell = StateCell(ProfileState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (ProfileState) -> Unit) = cell.observe(observer)

    fun restore(
        profile: PersonalProfile,
        changes: List<ProfileRecordChange>,
        pending: Set<String>,
    ) {
        publish(profile, changes, pending)
    }

    fun isSaved(id: Long) = id in current.saved

    fun rating(id: Long) = current.ratings[id.toString()] ?: 0

    fun icon(id: Long) = current.icons[id.toString()]

    fun note(id: Long) = current.notes[id.toString()]

    fun permits(mutation: ProfileMutation, metadataAvailable: Boolean): Boolean =
        !readOnly &&
            when (mutation) {
                is ProfileMutation.ToggleSavedEvent -> savedEditable
                is ProfileMutation.UpdateBadge -> true
                is ProfileMutation.SetArtistRating,
                is ProfileMutation.SetArtistIcon -> ratingsEditable && metadataAvailable
                is ProfileMutation.SetArtistNote -> notesEditable && metadataAvailable
            }

    fun mutate(
        mutation: ProfileMutation,
        metadataAvailable: Boolean,
        now: Double,
        changeID: String,
    ): Boolean {
        if (!permits(mutation, metadataAvailable)) return false
        val old = current
        val profile = ProfileReducer.apply(old.profile, mutation)
        if (profile == old.profile) return false
        val key = mutation.key
        val changes = old.changes.associateBy { it.key }.toMutableMap()
        if (key != "profile") {
            val version =
                ProfileVersion(
                    kotlin.math.round(
                        maxOf(now, (changes[key]?.version?.modifiedAt ?: -1e15) + .001) * 1000
                    ) / 1000,
                    changeID,
                )
            changes[key] =
                ProfileRecordChange(
                    key,
                    requireNotNull(ProfileRecords.value(profile, key)),
                    version,
                )
        }
        publish(profile, changes.values.toList(), old.pending + key)
        return true
    }

    private fun publish(
        profile: PersonalProfile,
        changes: List<ProfileRecordChange>,
        pending: Set<String>,
    ) {
        cell.set(ProfileState(profile, changes, pending))
    }
}

data class FriendProfileState(val profiles: List<SharedProfile> = emptyList())

class FriendsViewModel {
    private val cell = StateCell(FriendProfileState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (FriendProfileState) -> Unit) = cell.observe(observer)

    fun restore(profiles: List<SharedProfile>) {
        cell.set(FriendProfileState(profiles))
    }

    fun saving(eventID: Long) = current.profiles.filter { eventID in it.saved }

    fun rating(artistID: Long) =
        current.profiles.filter { p ->
            p.preferences.any { it.artistID == artistID && it.rating != 0 }
        }
}
