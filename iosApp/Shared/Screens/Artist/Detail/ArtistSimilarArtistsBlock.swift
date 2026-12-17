import SwiftUI

struct ArtistSimilarArtistsBlock: View {
    let artists: [Artist]
    @Environment(\.locale) private var locale
    @EnvironmentObject private var profile: FestivalProfileStore

    var body: some View {
        let byID = Dictionary(uniqueKeysWithValues: artists.map { ($0.id, $0) })
        ArtistDetailSimilarArtistsContent(
            title: Text("artist.similar-artists"),
            artists: artists.map {
                ArtistDetailSimilarData(
                    id: $0.id, title: $0.formattedName,
                    countries: localizedArtistCountryDescription(
                        rawValue: $0.countries, countryCodes: $0.countryCodes, locale: locale))
            }
        ) { id in
            if let artist = byID[id] { ArtistListRowImage(artist: artist, loadingStyle: .quiet) }
        } rating: { id in
            ArtistRatingListSlot(
                rating: profile.rating(for: id), iconName: profile.iconName(forArtistID: id),
                reservesSpace: false)
        } link: { id, label in
            NavigationLink(value: AppNavigationRoute.artist(id: id, highlightedEventId: nil)) { label }
        }
    }
}
