package de.leongeorgi.rudolstadt.profile

import de.leongeorgi.rudolstadt.festival.UserDataPolicy

data class ProfileState(
    val profile: PersonalProfile = PersonalProfile(),
    val changes: List<ProfileRecordChange> = emptyList(),
    val pending: Set<String> = emptySet(),
) {
    val saved: Set<Long> = profile.savedEventIDs.toSet()
    val positiveArtistIDs: Set<Long> =
        profile.artistPreferences.filter { it.rating > 0 }.mapTo(mutableSetOf()) { it.artistID }
    val ratings: Map<Long, Int> = profile.artistPreferences.associate { it.artistID to it.rating }
    val icons: Map<String, String> =
        profile.artistPreferences
            .mapNotNull { p -> p.iconName?.let { p.artistID.toString() to it } }
            .toMap()
    val notes: Map<String, String> =
        profile.artistNotes.associate { it.artistID.toString() to it.noteText }

    fun applyingLocalChange(
        mutation: ProfileMutation,
        policy: UserDataPolicy,
        metadataAvailable: Boolean,
        now: Double,
        changeID: String,
    ): ProfileState {
        if (!mutation.permitted(policy, metadataAvailable)) return this
        val updated = ProfileReducer.apply(profile, mutation)
        if (updated == profile) return this
        val key = mutation.key
        val changesByKey = changes.associateBy { it.key }.toMutableMap()
        if (key != "profile") {
            val version =
                ProfileVersion(
                    kotlin.math.round(
                        maxOf(now, (changesByKey[key]?.version?.modifiedAt ?: -1e15) + .001) * 1000
                    ) / 1000,
                    changeID,
                )
            changesByKey[key] =
                ProfileRecordChange(
                    key,
                    requireNotNull(ProfileRecords.value(updated, key)),
                    version,
                )
        }
        return ProfileState(updated, changesByKey.values.toList(), pending + key)
    }

    fun hasSamePlanningInputs(other: ProfileState): Boolean =
        saved == other.saved && ratings == other.ratings
}
