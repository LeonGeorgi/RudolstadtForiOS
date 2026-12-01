package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.profile.*

data class ProfileState(
    val profile: PersonalProfile = PersonalProfile(),
    val changes: List<ProfileRecordChange> = emptyList(),
    val pending: Set<String> = emptySet(),
    val recommendationRevision: Long = 0,
) {
    val saved: Set<Long> = profile.savedEventIDs.toSet()
    val positiveArtistIDs: Set<Long> =
        profile.artistPreferences.filter { it.rating > 0 }.mapTo(mutableSetOf()) { it.artistID }
    val ratings: Map<String, Int> =
        profile.artistPreferences.associate { it.artistID.toString() to it.rating }
    val icons: Map<String, String> =
        profile.artistPreferences
            .mapNotNull { p -> p.iconName?.let { p.artistID.toString() to it } }
            .toMap()
    val notes: Map<String, String> =
        profile.artistNotes.associate { it.artistID.toString() to it.noteText }
}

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

    private var deliveredRecommendationRevision = 0L

    fun consumeRecommendationChange(): Boolean {
        val changed = current.recommendationRevision != deliveredRecommendationRevision
        deliveredRecommendationRevision = current.recommendationRevision
        return changed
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
        val old = current
        val inputsChanged =
            old.profile.savedEventIDs != profile.savedEventIDs ||
                old.profile.artistPreferences.associate { it.artistID to it.rating } !=
                    profile.artistPreferences.associate { it.artistID to it.rating }
        cell.set(
            ProfileState(
                profile,
                changes,
                pending,
                old.recommendationRevision + if (inputsChanged) 1 else 0,
            )
        )
    }
}

enum class SyncAccount {
    CHECKING,
    LOCAL,
    AVAILABLE,
    UNAVAILABLE,
}

enum class SyncPhase {
    IDLE,
    SYNCING,
    ERROR,
}

data class SyncState(
    val account: SyncAccount = SyncAccount.CHECKING,
    val accountReason: String? = null,
    val phase: SyncPhase = SyncPhase.IDLE,
    val message: String? = null,
    val lastError: String? = null,
    val shared: Boolean = false,
    val preparingShare: Boolean = false,
    val participantCount: Int = 0,
    val refreshedAt: Double? = null,
    val failureGeneration: Long = 0,
) {
    val shouldWarn
        get() = account == SyncAccount.UNAVAILABLE || phase == SyncPhase.ERROR || lastError != null
}

class SyncViewModel {
    private val cell = StateCell(SyncState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (SyncState) -> Unit) = cell.observe(observer)

    fun account(status: SyncAccount, reason: String?) {
        cell.set(current.copy(account = status, accountReason = reason))
    }

    fun sync(phase: SyncPhase, message: String?, pending: Boolean) {
        if (phase == SyncPhase.ERROR)
            cell.set(
                current.copy(
                    phase = phase,
                    message = message,
                    lastError = message,
                    failureGeneration = current.failureGeneration + 1,
                )
            )
        else if (phase == SyncPhase.IDLE && current.lastError != null)
            cell.set(current.copy(phase = SyncPhase.ERROR, message = current.lastError))
        else
            cell.set(
                current.copy(
                    phase = if (phase == SyncPhase.IDLE && pending) SyncPhase.SYNCING else phase,
                    message = message,
                )
            )
    }

    fun assign(phase: SyncPhase, message: String?) {
        cell.set(current.copy(phase = phase, message = message))
    }

    fun confirmSuccess() {
        cell.set(current.copy(phase = SyncPhase.IDLE, message = null, lastError = null))
    }

    fun sharing(shared: Boolean, preparing: Boolean, participants: Int) {
        cell.set(
            current.copy(
                shared = shared,
                preparingShare = preparing,
                participantCount = participants,
            )
        )
    }

    fun refreshed(at: Double?) {
        cell.set(current.copy(refreshedAt = at))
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
