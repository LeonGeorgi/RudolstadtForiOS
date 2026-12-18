#if os(iOS)
import SwiftUI
import RudolstadtCore

struct FriendArtistRecommendationCard: View {
    let recommendation: FriendRecommendation
    let placement: RecommendationPlacement
    var imageTransition: ArtistImageTransition? = nil
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        let artist = recommendation.artist
        let contributions = recommendation.contributions
        RecommendationCard(title: artist.formattedName, placement: placement) {
            FriendRecommendationArtwork(artist: artist).id(artist.fullImageUrl ?? artist.thumbImageUrl)
        } activity: {
            AdaptiveProfileActivityRow(
                contributions: contributions.map { contribution in
                    ProfileActivityEntry(
                        id: contribution.key, badge: contribution.profile.badge.displayData,
                        activity: contribution.preference?.native
                            .badgeActivity(fallbackPositiveIcon: settings.likeIcon) ?? .savedEvent)
                }, backgroundColor: Color(.systemBackground),
                accessibilityText: contributions.map(\.reasonText).joined(separator: ", "))
        }
        .artistImageTransitionSource(imageTransition)
    }
}

private extension FriendContribution {
    var reasonText: String {
        let badge = profile.badge
        if let event {
            return String(
                format: friendsLocalizedString("friends.recommendations.reason.saved_event"),
                badge.displayName, FestivalDateUtilities.fullWeekDay(day: event.festivalDay),
                event.timeAsString, event.stage.localizedName)
        }
        if let preference {
            let key =
                preference.rating == 1
                ? "friends.recommendations.reason.rating.one" : "friends.recommendations.reason.rating.other"
            return String(format: friendsLocalizedString(key), badge.displayName, Int64(preference.rating))
        }
        return ""
    }
}

#endif
