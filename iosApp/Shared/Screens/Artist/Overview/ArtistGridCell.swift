import SwiftUI

struct ArtistGridCell: View {
    let artist: Artist
    var imageTransition: ArtistImageTransition? = nil
    let artistRating: Int
    let artistIconName: String?
    let friendRatingSummary: FriendArtistRatingSummary?

    @Environment(\.locale) private var locale

    private var countryDescription: String? {
        localizedArtistCountryDescription(
            rawValue: artist.countries,
            countryCodes: artist.countryCodes,
            locale: locale
        )
    }

    var body: some View {
        ArtistOverviewGridItem(title: artist.formattedName, subtitle: countryDescription) {
            ArtistImageView(artist: artist, fullImage: true, loadingStyle: .quiet)
        } rating: { ratingBadge } friends: {
            if let friendRatingSummary { FriendArtistRatingsBubble(summary: friendRatingSummary) }
        } decorateArtwork: { $0.artistImageTransitionSource(imageTransition) }
    }

    @ViewBuilder
    private var ratingBadge: some View {
        if artistRating != 0 {
            CompactArtistRatingSymbol(
                rating: artistRating,
                iconName: artistIconName,
                style: .imageOverlay,
                negativeColor: .white,
                negativeShadowColor: .black.opacity(0.5),
                negativeShadowRadius: 7,
                negativeShadowY: 3
            )
        } else {
            Color.clear
        }
    }
}

#if DEBUG
@MainActor
private struct ArtistGridCellPreview: View {
    var body: some View {
        let columns = Array(repeating: GridItem(.fixed(150), spacing: 16, alignment: .top), count: 2)
        LazyVGrid(columns: columns, spacing: 18) {
            sample("Stage / plain", .stage)
            sample("Stage / rated", .stage, offset: 1, rating: 3)
            sample("Dance / friend", .dance, friends: friendSummary(count: 1, artistID: 3001))
            sample("Dance / rated + friends", .dance, offset: 1, rating: 2,
                friends: friendSummary(count: 2, artistID: 3002))
            sample("Street / negative", .street, rating: -1, icon: "questionmark.circle.fill")
            sample("Street / full", .street, offset: 1, rating: 1,
                friends: friendSummary(count: 2, artistID: 3003))
            sample("Other / plain", .other)
            sample("Other / friend icon", .other, offset: 1, rating: -1, icon: "hand.thumbsdown.fill",
                friends: friendSummary(count: 1, artistID: 3004))
        }
        .padding()
    }

    private func sample(
        _ title: String, _ type: ArtistType, offset: Int = 0, rating: Int = 0,
        icon: String? = nil, friends: FriendArtistRatingSummary? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ArtistGridCell(
                artist: artist(type: type, offset: offset), artistRating: rating,
                artistIconName: icon, friendRatingSummary: friends)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func artist(type: ArtistType, offset: Int = 0) -> Artist {
        let artists = PreviewMockData.festivalData.artists
            .filter { artist in
                artist.artistType == type && artist.fullImageUrl != nil
            }

        guard !artists.isEmpty else {
            return Artist.example
        }

        return artists[min(offset, artists.count - 1)]
    }

    private func friendSummary(
        count: Int,
        artistID: Int
    ) -> FriendArtistRatingSummary {
        let badges = [
            FestivalProfileBadge(displayName: "Maya", hue: 345),
            FestivalProfileBadge(displayName: "Sam", hue: 165),
            FestivalProfileBadge(displayName: "Jo", hue: 75),
        ]
        let entries = badges.prefix(count).enumerated().map { index, badge in
            FriendArtistRatingSummary.Entry(
                profileID: "artist-grid-preview-\(index)",
                badge: badge,
                preference: FestivalArtistPreference(
                    artistID: artistID,
                    rating: index == 0 ? 2 : -1,
                    iconName: index == 0 ? nil : "questionmark.circle.fill"
                )
            )
        }

        return FriendArtistRatingSummary(entries: entries)
    }
}

struct ArtistGridCell_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        ArtistGridCellPreview()
            .previewMockEnvironment(suiteName: "ArtistGridCellPreview")
            .previewLayout(.sizeThatFits)
    }
}
#endif
