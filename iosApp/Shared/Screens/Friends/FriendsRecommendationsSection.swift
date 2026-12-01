#if os(iOS)
import SwiftUI

/// Feature adapter: recommendation preparation and navigation stay outside the reusable area.
struct FriendsRecommendationsSection: View {
    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friendProfiles: FriendProfilesStore
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let recommendations = FriendRecommendationContext(
            artists: festivalData.artists, events: festivalData.events, locale: locale
        ).recommendations(
            friendProfiles: friendProfiles.state.profiles,
            savedEventIDs: profile.savedEvents, ratings: profile.ratings)

        Section {
            FriendRecommendationsContent(items: recommendations,
                emptyMessage: Text("friends.ui.recommendations.empty")) {
                NavigationLink(value: AppNavigationRoute.friendsTogether(kind: .recommendations)) {
                    FriendSectionLinkLabel(title: Text("friends.recommendations.title"))
                }
                .buttonStyle(.plain)
                .navigationLinkIndicatorVisibility(.hidden)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("friends-recommendations")
            } tile: { recommendation in
                let imageTransition = ArtistImageTransition(
                    id: recommendation.id, namespace: imageTransitionNamespace)
                NavigationLink(value: AppNavigationRoute.artist(
                    id: recommendation.id, highlightedEventId: recommendation.highlightedEventID,
                    imageTransition: imageTransition)) {
                    FriendArtistRecommendationTile(recommendation: recommendation, imageTransition: imageTransition)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("friend-recommendation-\(recommendation.id)")
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }
}

#endif
