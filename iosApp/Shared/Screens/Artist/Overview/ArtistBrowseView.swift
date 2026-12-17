import SwiftUI

struct ArtistBrowseView: View {
    let artists: [Artist]
    @ObservedObject var state: ArtistOverviewState
    @EnvironmentObject private var settings: UserSettings
    let emptyMessageKey: LocalizedStringKey
    let navigationTitleKey: LocalizedStringKey
    let navigate: (AppNavigationRoute) -> Void

    @Namespace private var imageTransitionNamespace

    var body: some View {
        let clearFilters: (() -> Void)? = state.hasActiveFilters ? { state.clearFilters() } : nil
        ArtistOverviewScreenContent(entries: artists, layout: settings.artistOverviewLayout,
            emptyMessageKey: emptyMessageKey, titleKey: navigationTitleKey, searchText: $state.searchText,
            clearFilters: clearFilters) { artist, grid in
            ArtistOverviewCell(artist: artist, imageTransition: transition(id: artist.id, grid: grid))
        } link: { id, grid, label in
            NavigationLink(value: AppNavigationRoute.artist(id: id, highlightedEventId: nil,
                imageTransition: transition(id: id, grid: grid))) { label }
        }
            toolbar: {
                ArtistListToolbar(state: state,
                    showWorldMap: showWorldMap)
            }
    }

    private func transition(id: Int, grid: Bool) -> ArtistImageTransition? {
        grid ? ArtistImageTransition(id: id, namespace: imageTransitionNamespace) : nil
    }

    private func showWorldMap() {
        navigate(.artistWorldMap)
    }
}

#if DEBUG
    @MainActor
    private struct ArtistBrowseViewPreview: View {
        @StateObject private var state = ArtistOverviewState()

        private var previewArtists: [Artist] {
            Array(
                PreviewMockData.festivalData.artists
                    .filter { artist in
                        !artist.hiddenFromArtistList && artist.fullImageUrl != nil
                    }
                    .prefix(18)
            )
        }

        var body: some View {
            NavigationStack {
                ArtistBrowseView(
                    artists: ArtistOverviewIndex(previewArtists).matching(
                        favoritesOnly: false,
                        ratings: [:]
                    ),
                    state: state,
                    emptyMessageKey: "artists.none-found",
                    navigationTitleKey: "artists.title",
                    navigate: { _ in }
                )
                .navigationDestination(for: AppNavigationRoute.self) { _ in
                    EmptyView()
                }
            }
        }
    }

    struct ArtistBrowseView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            ArtistBrowseViewPreview()
                .previewMockEnvironment(suiteName: "ArtistBrowseViewPreview")
        }
    }
#endif
