#if os(iOS)
    import SwiftUI

    struct FriendsTogetherListView: View {

        @Environment(\.festivalData) private var festivalData

        var body: some View {
            FriendsTogetherRecommendations(
                context: FriendRecommendationContext(
                    artists: festivalData.artists, events: festivalData.events))
        }
    }

    private struct FriendsTogetherRecommendations: View {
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
