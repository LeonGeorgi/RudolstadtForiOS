import SwiftUI

struct ArtistOverviewState {
    var searchText = ""
    var favoriteArtistsOnly = false
    var selectedGroups: [String: String] = [:]

    var hasActiveFilters: Bool { !selectedGroups.isEmpty }
    mutating func clearFilters() { selectedGroups.removeAll() }
}

struct ArtistBrowseView: View {
    let index: ArtistOverviewIndex
    var navigate: (AppNavigationRoute) -> Void = { _ in }

    @Environment(\.locale) private var locale
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var settings: UserSettings
    @State private var state = ArtistOverviewState()
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let artists = index.matching(
            favoritesOnly: state.favoriteArtistsOnly, ratings: profile.state.ratings,
            searchTerm: state.searchText, selectedGroups: state.selectedGroups, locale: locale)
        ArtistOverviewScreenContent(
            entries: artists, layout: settings.artistOverviewLayout,
            emptyMessageKey: state.favoriteArtistsOnly ? "artists.saved.empty" : "artists.none-found",
            titleKey: state.favoriteArtistsOnly ? "rated_artists.title" : "artists.title",
            searchText: $state.searchText, clearFilters: state.hasActiveFilters ? { state.clearFilters() } : nil
        ) { artist, grid in
            ArtistOverviewCell(artist: artist, imageTransition: transition(id: artist.id, grid: grid))
        } link: { id, grid, label in
            NavigationLink(
                value: AppNavigationRoute.artist(
                    id: id, highlightedEventId: nil, imageTransition: transition(id: id, grid: grid))
            ) { label }
        } toolbar: {
            ArtistListToolbar(state: $state, showWorldMap: { navigate(.artistWorldMap) })
        }
    }

    private func transition(id: Int, grid: Bool) -> ArtistImageTransition? {
        grid ? ArtistImageTransition(id: id, namespace: imageTransitionNamespace) : nil
    }
}

#if DEBUG
@MainActor private struct ArtistBrowseViewPreview: View {

    private var previewArtists: [Artist] {
        Array(
            PreviewMockData.festivalData.artists
                .filter { artist in !artist.hiddenFromArtistList && artist.fullImageUrl != nil }.prefix(18))
    }

    var body: some View {
        NavigationStack {
            ArtistBrowseView(index: ArtistOverviewIndex(previewArtists))
                .navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
    }
}

struct ArtistBrowseView_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        ArtistBrowseViewPreview().previewMockEnvironment(suiteName: "ArtistBrowseViewPreview")
    }
}
#endif
