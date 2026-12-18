import SwiftUI

struct ArtistListView: View {
    @State private var indexCache = ArtistOverviewIndexCache()
    var navigate: (AppNavigationRoute) -> Void = { _ in }

    @Environment(\.locale) private var locale
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var settings: UserSettings
    @State private var state = ArtistOverviewState()
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let index = indexCache.index(for: festivalData, locale: locale)
        let artists = index.matching(
            favoritesOnly: state.favoriteArtistsOnly, ratings: profile.state.ratings,
            searchTerm: state.searchText, selectedGroups: state.selectedGroups, locale: locale)
        ArtistCollection(
            entries: artists, layout: $settings.artistOverviewLayout, state: $state, groups: filterGroups,
            showsDiscovery: festivalData.tags.contains(where: \.isDiscoverable),
            onShowWorldMap: { navigate(.artistWorldMap) }
        ) { artist, grid in
            let transition = grid ? ArtistImageTransition(id: artist.id, namespace: imageTransitionNamespace) : nil
            NavigationLink(
                value: AppNavigationRoute.artist(id: artist.id, highlightedEventId: nil, imageTransition: transition)
            ) {
                ArtistOverviewCell(artist: artist, imageTransition: transition)
            }
        } discovery: {
            NavigationLink(value: AppNavigationRoute.programDiscovery(tagID: nil)) {
                Label("program.discovery.title", systemImage: "tag")
            }
        }
        .task { ArtistWorldMapView.preloadResources() }
    }

    private var filterGroups: [ArtistOverviewFilterGroup] {
        festivalData.features.groupings.map { grouping in
            .init(
                id: grouping.id, title: grouping.title.resolved(),
                options: grouping.groups.map { .init(id: $0.id, title: $0.title.resolved()) })
        }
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
            ArtistListView()
                .environment(\.festivalData, FestivalData(artists: previewArtists, areas: [], stages: [], events: []))
                .navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
    }
}

struct ArtistBrowseView_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        ArtistBrowseViewPreview().previewMockEnvironment(suiteName: "ArtistBrowseViewPreview")
    }
}

struct ArtistListView_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        NavigationStack {
            ArtistListView().navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewMockEnvironment(suiteName: "ArtistListViewPreview")
    }
}
#endif
