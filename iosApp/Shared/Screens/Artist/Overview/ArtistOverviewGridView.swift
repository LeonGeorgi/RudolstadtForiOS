import SwiftUI

struct ArtistOverviewGridView: View {
    let artists: [Artist]
    let gridDensity: ArtistGridDensity
    let emptyMessageKey: LocalizedStringKey

    @Environment(\.locale) private var locale
    @Namespace private var imageTransitionNamespace

    var body: some View {
        let rows = ArtistOverviewRows(artists: artists, locale: locale, imageTransitionNamespace: imageTransitionNamespace)
        let byID = rows.byID
        ArtistOverviewItemsContent(entries: rows.entries, layout: gridDensity == .comfortable ? .comfortableGrid : .compactGrid,
            emptyMessageKey: emptyMessageKey) { item, grid in
            if let artist = byID[item.id] {
                ArtistOverviewCell(artist: artist, imageTransition: rows.transition(id: item.id, grid: grid))
            }
        } link: { id, grid, label in rows.link(id: id, grid: grid, label: label) }
    }
}

#if DEBUG
    @MainActor
    private struct ArtistOverviewGridViewPreview: View {
        private var previewArtists: [Artist] {
            let artists = PreviewMockData.festivalData.artists
                .filter { artist in
                    !artist.hiddenFromArtistList && artist.fullImageUrl != nil
                }
            let preferredTypes: [ArtistType] = [.stage, .dance, .street, .other]
            let preferredArtists = preferredTypes.compactMap { artistType in
                artists.first { $0.artistType == artistType }
            }
            let fillerArtists = artists.filter { artist in
                !preferredArtists.contains { $0.id == artist.id }
            }

            return Array((preferredArtists + fillerArtists).prefix(12))
        }

        var body: some View {
            NavigationStack {
                ArtistOverviewGridView(
                    artists: previewArtists,
                    gridDensity: .comfortable,
                    emptyMessageKey: "artists.none-found"
                )
                .navigationTitle("artists.title")
                .navigationDestination(for: AppNavigationRoute.self) { _ in
                    EmptyView()
                }
            }
        }
    }

    struct ArtistOverviewGridView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            ArtistOverviewGridViewPreview()
                .previewMockEnvironment(suiteName: "ArtistOverviewGridViewPreview")
        }
    }
#endif
