package de.leongeorgi.rudolstadt.profile

data class ProfileState(
    val profile: PersonalProfile = PersonalProfile(),
    val changes: List<ProfileRecordChange> = emptyList(),
    val pending: Set<String> = emptySet(),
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

    fun hasSamePlanningInputs(other: ProfileState): Boolean =
        saved == other.saved && ratings == other.ratings
}
