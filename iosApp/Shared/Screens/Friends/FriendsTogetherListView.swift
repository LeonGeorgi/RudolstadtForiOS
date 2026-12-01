#if os(iOS)
    import SwiftUI

    struct FriendsTogetherListView: View {
        let kind: FriendsTogetherListKind

        @Environment(\.festivalData) private var festivalData
        @Environment(\.locale) private var locale

        var body: some View {
            FriendsTogetherRecommendations(
                kind: kind,
                context: FriendRecommendationContext(
                    artists: festivalData.artists, events: festivalData.events, locale: locale))
        }
    }

    private struct FriendsTogetherRecommendations: View {
        let kind: FriendsTogetherListKind
        let context: FriendRecommendationContext
        @EnvironmentObject private var profile: FestivalProfileStore
        @EnvironmentObject private var friends: FriendProfilesStore
        @Namespace private var imageTransitionNamespace

        var body: some View {
            let recommendations = context.recommendations(
                friendProfiles: sortedFriendProfiles(friends.state.profiles),
                savedEventIDs: profile.savedEvents, ratings: profile.ratings)
            FriendRecommendationListContent(items: recommendations) { recommendation in
                let imageTransition = ArtistImageTransition(
                    id: recommendation.id, namespace: imageTransitionNamespace)
                NavigationLink(
                    value: AppNavigationRoute.artist(
                        id: recommendation.artist.id,
                        highlightedEventId: recommendation.highlightedEventID,
                        imageTransition: imageTransition
                    )
                ) {
                    FriendArtistRecommendationCard(
                        recommendation: recommendation, imageTransition: imageTransition)
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
        }

        private var navigationTitle: LocalizedStringKey {
            switch kind {
            case .recommendations:
                return "friends.recommendations.title"
            }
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
                    FriendsTogetherListView(kind: .recommendations)
                        .navigationDestination(for: AppNavigationRoute.self) { _ in
                            EmptyView()
                        }
                }
                .previewEnvironment(environment)
            }
        }
    #endif
#endif
