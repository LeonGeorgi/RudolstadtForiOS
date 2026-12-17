#if os(iOS)
import SwiftUI
import RudolstadtCore

struct FriendArtistRecommendationCard: View {
    let recommendation: FriendRecommendation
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
    let recommendation: FriendRecommendation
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
    let contributions: [FriendContribution]
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        AdaptiveProfileActivityRow(
            contributions: contributions.map { contribution in
                ProfileActivityEntry(
                    id: contribution.key,
                    badge: contribution.profile.badge.displayData,
                    activity: contribution.preference?.native.badgeActivity(fallbackPositiveIcon: settings.likeIcon)
                        ?? .savedEvent)
            },
            backgroundColor: Color(.systemBackground),
            accessibilityText: contributions.map(\.reasonText).joined(separator: ", "))
    }
}

private extension FriendContribution {
    var reasonText: String {
        let badge = profile.badge
        if let event {
            return String(
                format: friendsLocalizedString("friends.recommendations.reason.saved_event"),
                badge.displayName,
                FestivalDateUtilities.fullWeekDay(day: event.festivalDay),
                event.timeAsString,
                event.stage.localizedName
            )
        }
        if let preference {
            let key = preference.rating == 1
                ? "friends.recommendations.reason.rating.one"
                : "friends.recommendations.reason.rating.other"
            return String(
                format: friendsLocalizedString(key),
                badge.displayName,
                Int64(preference.rating)
            )
        }
        return ""
    }
}

#endif
