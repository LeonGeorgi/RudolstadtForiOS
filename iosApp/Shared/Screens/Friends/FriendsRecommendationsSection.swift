#if os(iOS)
import SwiftUI
import RudolstadtCore

func sortedFriendProfiles(_ profiles: [SharedFestivalProfile]) -> [SharedFestivalProfile] {
    profiles.sorted { lhs, rhs in
        lhs.badge.displayName.localizedCaseInsensitiveCompare(rhs.badge.displayName)
            == .orderedAscending
    }
}

extension FriendDiscovery {
    convenience init(artists: [Artist], events: [Event]) {
        self.init(artists: artists, events: events) { $0.formattedName }
    }

    func recommendations(friendProfiles: [SharedFestivalProfile], own: ProfileState) -> [FriendRecommendation] {
        recommendations(profiles: friendProfiles, own: own, collation: KotlinCore.localizedCollation) {
            $0.badge.displayName
        }
    }
}

extension FriendRecommendation: @retroactive Identifiable {
    public var id: Int { artist.id }
}

struct FriendsRecommendationsSection: View {
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friendProfiles: FriendProfilesStore
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let recommendations = FriendDiscovery(
            artists: festivalData.artists, events: festivalData.events
        ).recommendations(
            friendProfiles: friendProfiles.state.profiles,
            own: profile.state)

        Section {
            FriendRecommendationsContent(items: recommendations,
                emptyMessage: Text("friends.ui.recommendations.empty")) {
                NavigationLink(value: AppNavigationRoute.friendRecommendations) {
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
                    id: recommendation.id, highlightedEventId: recommendation.highlightedEventID?.intValue,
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

struct FriendsTogetherListView: View {
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let recommendations = FriendDiscovery(
            artists: festivalData.artists, events: festivalData.events
        ).recommendations(
            friendProfiles: sortedFriendProfiles(friends.state.profiles),
            own: profile.state)
        FriendRecommendationListContent(items: recommendations) { recommendation in
            let imageTransition = ArtistImageTransition(
                id: recommendation.id, namespace: imageTransitionNamespace)
            NavigationLink(
                value: AppNavigationRoute.artist(
                    id: recommendation.artist.id,
                    highlightedEventId: recommendation.highlightedEventID?.intValue,
                    imageTransition: imageTransition
                )
            ) {
                FriendArtistRecommendationCard(
                    recommendation: recommendation, imageTransition: imageTransition)
            }
        }
        .navigationTitle("friends.recommendations.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#if DEBUG
    struct FriendsTogetherListView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            let environment = PreviewMockData.makeEnvironment(
                suiteName: "FriendsTogetherListViewPreview"
            )

            return NavigationStack {
                FriendsTogetherListView()
                    .navigationDestination(for: AppNavigationRoute.self) { _ in
                        EmptyView()
                    }
            }
            .previewEnvironment(environment)
        }
    }
#endif
#endif
