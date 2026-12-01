import SwiftUI

struct ArtistOverviewListView: View {
    let artists: [Artist]
    let emptyMessageKey: LocalizedStringKey

    @Environment(\.locale) private var locale
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let rows = ArtistOverviewRows(artists: artists, locale: locale, imageTransitionNamespace: imageTransitionNamespace)
        let byID = rows.byID
        ArtistOverviewItemsContent(entries: rows.entries, layout: .list,
            emptyMessageKey: emptyMessageKey) { item, grid in
            if let artist = byID[item.id] {
                ArtistOverviewCell(artist: artist, imageTransition: rows.transition(id: item.id, grid: grid))
            }
        } link: { id, grid, label in rows.link(id: id, grid: grid, label: label) }
    }
}

#if DEBUG
    @MainActor
    private struct ArtistOverviewListViewPreview: View {
        private var previewArtists: [Artist] {
            Array(
                PreviewMockData.festivalData.artists
                    .filter { artist in
                        !artist.hiddenFromArtistList && artist.fullImageUrl != nil
                    }
                    .prefix(14)
            )
        }

        var body: some View {
            NavigationStack {
                ArtistOverviewListView(
                    artists: previewArtists,
                    emptyMessageKey: "artists.none-found"
                )
                .navigationTitle("artists.title")
                .navigationDestination(for: AppNavigationRoute.self) { _ in
                    EmptyView()
                }
            }
        }
    }

    struct ArtistOverviewListView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            ArtistOverviewListViewPreview()
                .previewMockEnvironment(suiteName: "ArtistOverviewListViewPreview")
        }
    }
#endif
