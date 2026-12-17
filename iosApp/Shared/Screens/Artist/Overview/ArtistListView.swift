import Foundation
import SwiftUI

struct ArtistListView: View {
    let navigate: (AppNavigationRoute) -> Void

    @Environment(\.festivalData) private var festivalData
    @State private var indexCache = ArtistOverviewIndexCache()
    @Environment(\.locale) private var locale

    init(navigate: @escaping (AppNavigationRoute) -> Void = { _ in }) {
        self.navigate = navigate
    }

    var body: some View {
        ArtistFilteredListView(
            index: indexCache.index(for: festivalData.artists, locale: locale),
            navigate: navigate)
    }
}

private struct ArtistFilteredListView: View {
    let index: ArtistOverviewIndex
    let navigate: (AppNavigationRoute) -> Void
    @Environment(\.locale) private var locale
    @EnvironmentObject private var profile: FestivalProfileStore
    @StateObject private var overviewState = ArtistOverviewState()

    private var navigationTitleKey: LocalizedStringKey {
        overviewState.favoriteArtistsOnly
            ? "rated_artists.title" : "artists.title"
    }

    var body: some View {
        let artists = index.matching(
            favoritesOnly: overviewState.favoriteArtistsOnly, ratings: profile.state.ratings,
            searchTerm: overviewState.searchText, selectedGroups: overviewState.selectedGroups,
            locale: locale)

        ArtistBrowseView(
            artists: artists,
            state: overviewState,
            emptyMessageKey: overviewState.favoriteArtistsOnly ? "artists.saved.empty" : "artists.none-found",
            navigationTitleKey: navigationTitleKey,
            navigate: navigate
        )
        .task {
            ArtistWorldMapView.preloadResources()
        }
    }
}

#if DEBUG
    struct ArtistListView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            NavigationStack {
                ArtistListView()
                    .navigationDestination(for: AppNavigationRoute.self) { _ in
                        EmptyView()
                    }
            }
            .previewMockEnvironment(suiteName: "ArtistListViewPreview")
        }
    }
#endif
