#if os(iOS)
import SwiftUI

struct FriendArtistRecommendationCard: View {
    let recommendation: FriendArtistRecommendation
    var imageTransition: ArtistImageTransition? = nil

    var body: some View {
        RecommendationCard(title: recommendation.artist.formattedName) {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        } activity: {
            FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
        }
        .artistImageTransitionSource(imageTransition)
    }
}

struct FriendArtistRecommendationTile: View {
    let recommendation: FriendArtistRecommendation
    var imageTransition: ArtistImageTransition? = nil

    var body: some View {
        RecommendationTile(title: recommendation.artist.formattedName) {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        } activity: {
            FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
        }
        .artistImageTransitionSource(imageTransition)
    }
}

private struct FriendArtistRecommendationActivityRow: View {
    let contributions: [FriendArtistRecommendation.Contribution]
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        AdaptiveProfileActivityRow(
            contributions: contributions.map { contribution in
                let activity: ProfileActivityBadge.Activity
                switch contribution.kind {
                case .savedEvent: activity = .savedEvent
                case .rating(let preference):
                    activity = preference.badgeActivity(fallbackPositiveIcon: settings.likeIcon)
                }
                return ProfileActivityEntry(id: contribution.id, badge: contribution.badge.displayData,
                                            activity: activity)
            },
            backgroundColor: Color(.systemBackground),
            accessibilityText: contributions.map(\.reasonText).joined(separator: ", "))
    }
}

private extension FriendArtistRecommendation.Contribution {
    var reasonText: String {
        switch kind {
        case .savedEvent(let event):
            return String(
                format: friendsLocalizedString("friends.recommendations.reason.saved_event"),
                badge.displayName,
                FestivalDateUtilities.fullWeekDay(day: event.festivalDay),
                event.timeAsString,
                event.stage.localizedName
            )
        case .rating(let preference):
            let key = preference.rating == 1
                ? "friends.recommendations.reason.rating.one"
                : "friends.recommendations.reason.rating.other"
            return String(
                format: friendsLocalizedString(key),
                badge.displayName,
                Int64(preference.rating)
            )
        }
    }
}

#endif
