#if os(iOS)
import SwiftUI
import RudolstadtCore

func sortedFriendProfiles(_ profiles: [SharedFestivalProfile]) -> [SharedFestivalProfile] {
    profiles.sorted { lhs, rhs in
        lhs.badge.displayName.localizedCaseInsensitiveCompare(rhs.badge.displayName) == .orderedAscending
    }
}

extension FriendDiscovery {
    convenience init(artists: [Artist], events: [Event]) {
        self.init(artists: artists, events: events) { $0.formattedName }
    }

    func recommendations(friendProfiles: [SharedFestivalProfile], own: ProfileState) -> [FriendRecommendation]
    {
        recommendations(profiles: friendProfiles, own: own, collation: KotlinCore.localizedCollation) {
            $0.badge.displayName
        }
    }
}

extension FriendRecommendation: @retroactive Identifiable { public var id: Int { artist.id } }

struct FriendsRecommendations: View {
    let placement: RecommendationPlacement
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let profiles = placement == .grid ? sortedFriendProfiles(friends.profiles) : friends.profiles
        let items = FriendDiscovery(artists: festivalData.artists, events: festivalData.events)
            .recommendations(friendProfiles: profiles, own: profile.state)

        switch placement {
        case .grid:
            FriendRecommendationListContent(items: items, card: artistLink)
                .navigationTitle("friends.recommendations.title").navigationBarTitleDisplayMode(.inline)
        case .carousel:
            Section {
                FriendRecommendationsContent(
                    items: items, emptyMessage: Text("friends.ui.recommendations.empty")
                ) {
                    NavigationLink(value: AppNavigationRoute.friendRecommendations) {
                        FriendSectionLinkLabel(title: Text("friends.recommendations.title"))
                    }
                    .buttonStyle(.plain).navigationLinkIndicatorVisibility(.hidden)
                    .accessibilityAddTraits(.isHeader).accessibilityIdentifier("friends-recommendations")
                } tile: { recommendation in
                    artistLink(recommendation).buttonStyle(.plain)
                        .accessibilityIdentifier("friend-recommendation-\(recommendation.id)")
                }
                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
        }
    }

    private func artistLink(_ recommendation: FriendRecommendation) -> some View {
        let transition = ArtistImageTransition(id: recommendation.id, namespace: imageTransitionNamespace)
        let destination = AppNavigationRoute.artist(
            id: recommendation.id, highlightedEventId: recommendation.highlightedEventID?.intValue,
            imageTransition: transition)
        return NavigationLink(value: destination) {
            FriendArtistRecommendationCard(
                recommendation: recommendation, placement: placement, imageTransition: transition)
        }
    }
}

#if DEBUG
struct FriendsRecommendations_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        let environment = PreviewMockData.makeEnvironment(suiteName: "FriendsTogetherListViewPreview")

        return NavigationStack {
            FriendsRecommendations(placement: .grid).navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewEnvironment(environment)
    }
}
#endif
#endif
