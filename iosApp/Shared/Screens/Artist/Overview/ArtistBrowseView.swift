import SwiftUI

struct ArtistBrowseView: View {
    let artists: [Artist]
    @ObservedObject var state: ArtistOverviewState
    @EnvironmentObject private var settings: UserSettings
    let currentTipID: String?
    let emptyMessageKey: LocalizedStringKey
    let browseGenreOptions: [BrowseTaxonomyEntry]
    let localizedBrowseGenreLabel: (String) -> String
    let navigationTitleKey: LocalizedStringKey
    let navigate: (AppNavigationRoute) -> Void

    @Environment(\.locale) private var locale
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let rows = ArtistOverviewRows(artists: artists, locale: locale, imageTransitionNamespace: imageTransitionNamespace)
        let byID = rows.byID
        ArtistOverviewScreenContent(entries: rows.entries, layout: settings.artistOverviewLayout,
            emptyMessageKey: emptyMessageKey, titleKey: navigationTitleKey, searchText: $state.searchText) { item, grid in
            if let artist = byID[item.id] {
                ArtistOverviewCell(artist: artist, imageTransition: rows.transition(id: item.id, grid: grid))
            }
        } link: { id, grid, label in rows.link(id: id, grid: grid, label: label) }
            toolbar: {
                ArtistListToolbar(state: state, currentTipID: currentTipID,
                    browseGenreOptions: browseGenreOptions, localizedBrowseGenreLabel: localizedBrowseGenreLabel,
                    showWorldMap: showWorldMap)
            }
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
                    currentTipID: nil,
                    emptyMessageKey: "artists.none-found",
                    browseGenreOptions: [],
                    localizedBrowseGenreLabel: { $0 },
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
