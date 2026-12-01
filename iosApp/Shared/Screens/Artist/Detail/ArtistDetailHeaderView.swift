import SwiftUI

struct ArtistDetailImageView: View {
    typealias Presentation = ArtistDetailImagePresentation
    let artist: Artist
    let presentation: Presentation
    @Environment(\.artistDetailTheme) private var theme
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isShowingFullImage = false

    var body: some View {
        Group {
            if let fullImageURL = artist.fullImageUrl {
                Button {
                    isShowingFullImage = true
                } label: {
                    presentedImage
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(imageButtonAccessibilityLabel))
                .fullScreenCover(isPresented: $isShowingFullImage) {
                    ZoomableRemoteImageViewer(url: fullImageURL)
                }
            } else {
                presentedImage
            }
        }
    }

    private var presentedImage: some View {
        ArtistDetailArtwork(presentation: presentation, borderColor: theme.imageBorder,
                            isCompactHeight: verticalSizeClass == .compact) { decodingSize in
            ArtistImageView(artist: artist, fullImage: true, decodingSize: decodingSize)
        }
    }

    private var imageButtonAccessibilityLabel: String {
        String.localizedStringWithFormat(
            NSLocalizedString(
                "artist.image.open",
                comment: "Open an artist image full screen"
            ),
            artist.formattedName
        )
    }
}

struct ArtistDetailLinksView: View {
    let artist: Artist
    let topPadding: CGFloat
    let openURL: (URL) -> Void

    private let previewPlayer: AppleMusicPreviewPlayer

    init(
        artist: Artist,
        topPadding: CGFloat = 0,
        previewPlayer: AppleMusicPreviewPlayer,
        openURL: @escaping (URL) -> Void
    ) {
        self.artist = artist
        self.topPadding = topPadding
        self.previewPlayer = previewPlayer
        self.openURL = openURL
    }

    @EnvironmentObject var dataStore: DataStore

    private var artistLinks: ArtistLinks? {
        if let exact = dataStore.artistLinks?[artist.name] {
            return exact
        }

        let normalizedName = normalizeArtistLinkKey(artist.name)
        return dataStore.artistLinks?[normalizedName]
    }

    private var hasArtistLinks: Bool {
        artistLinks?.hasLinks ?? false
    }

    private var appleMusicReference: AppleMusicCatalogReference? {
        artistLinks?.appleMusicPreviewReference
    }

    private var showsPreviewButton: Bool {
        appleMusicReference != nil
    }

    private var appleMusicLinkURL: URL? {
        guard let appleMusicURL = artistLinks?.appleMusicURL else {
            return nil
        }
        return URL(string: appleMusicURL)
    }

    private var hasAnyLinks: Bool {
        artist.url != nil
            || artist.facebookUrl != nil
            || artist.instagramUrl != nil
            || hasArtistLinks
    }

    private func openPreferInstalledApp(_ url: URL) {
        UIApplication.shared.open(
            url,
            options: [.universalLinksOnly: true]
        ) { success in
            if !success {
                openURL(url)
            }
        }
    }


    private var destinations: [(data: ArtistDetailLinkData, url: URL, preferInstalledApp: Bool)] {
        var result: [(ArtistDetailLinkData, URL, Bool)] = []
        if let value = artist.url, let url = URL(string: value) {
            result.append((.init(id: "website", label: Text("artist.website"), icon: Image(systemName: "globe")), url, false))
        }
        if let url = artist.facebookUrl {
            result.append((.init(id: "facebook", label: Text("Facebook"), icon: Image("facebook"), scale: 1.15), url, true))
        }
        if let url = artist.instagramUrl {
            result.append((.init(id: "instagram", label: Text("Instagram"), icon: Image("instagram")), url, true))
        }
        if let value = artistLinks?.spotifyURL, let url = URL(string: value) {
            result.append((.init(id: "spotify", label: Text("Spotify"), icon: Image("spotify"), scale: 1.15), url, true))
        }
        return result
    }

    var body: some View {
        let destinations = destinations
        ArtistDetailLinksPanel(hasLinks: hasAnyLinks, showsPreview: showsPreviewButton,
            appleMusic: appleMusicLinkURL.map { _ in
                ArtistDetailLinkData(id: "appleMusic", label: Text("Apple Music"), icon: Image(systemName: "music.note"))
            }, links: destinations.map(\.data), attribution: Text("artist.preview.attribution"), topPadding: topPadding) {
            if let appleMusicReference {
                ArtistAppleMusicPreviewButton(player: previewPlayer, reference: appleMusicReference)
            }
        } onOpenLink: { id in
            if id == "appleMusic", let url = appleMusicLinkURL { openPreferInstalledApp(url) }
            else if let destination = destinations.first(where: { $0.data.id == id }) {
                if destination.preferInstalledApp { openPreferInstalledApp(destination.url) }
                else { openURL(destination.url) }
            }
        }
    }
}
