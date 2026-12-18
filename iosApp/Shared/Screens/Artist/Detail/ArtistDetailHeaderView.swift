import SwiftUI

struct ArtistDetailImageView: View {
    let artist: Artist
    let presentation: ArtistDetailImagePresentation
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
                .buttonStyle(.plain).accessibilityLabel(Text(imageButtonAccessibilityLabel))
                .fullScreenCover(isPresented: $isShowingFullImage) {
                    ZoomableRemoteImageViewer(url: fullImageURL)
                }
            } else {
                presentedImage
            }
        }
    }

    private var presentedImage: some View {
        ArtistDetailArtwork(
            presentation: presentation, borderColor: theme.imageBorder,
            isCompactHeight: verticalSizeClass == .compact
        ) { decodingSize in ArtistImageView(artist: artist, fullImage: true, decodingSize: decodingSize) }
    }

    private var imageButtonAccessibilityLabel: String {
        String.localizedStringWithFormat(
            NSLocalizedString("artist.image.open", comment: "Open an artist image full screen"),
            artist.formattedName)
    }
}

struct ArtistDetailLinksView: View {
    let artist: Artist
    let topPadding: CGFloat
    let previewPlayer: AppleMusicPreviewPlayer
    let openURL: (URL) -> Void

    private func openPreferInstalledApp(_ url: URL) {
        UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { success in
            if !success { openURL(url) }
        }
    }

    private func buttons(spotifyURL: String?) -> [ArtistDetailLinkButton] {
        var links: [ArtistDetailLinkButton] = []
        if let url = artist.linkURL("website") {
            links.append(.init(id: "website", label: Text("artist.website"), icon: Image(systemName: "globe")) {
                openURL(url)
            })
        }
        if let url = artist.linkURL("facebook") {
            links.append(.init(id: "facebook", label: Text("Facebook"), icon: Image("facebook"), scale: 1.15) {
                openPreferInstalledApp(url)
            })
        }
        if let url = artist.linkURL("instagram") {
            links.append(.init(id: "instagram", label: Text("Instagram"), icon: Image("instagram")) {
                openPreferInstalledApp(url)
            })
        }
        if let url = spotifyURL.flatMap(URL.init(string:)) {
            links.append(.init(id: "spotify", label: Text("Spotify"), icon: Image("spotify"), scale: 1.15) {
                openPreferInstalledApp(url)
            })
        }
        return links
    }

    var body: some View {
        let music = artist.musicLinks
        let reference = music?.appleMusicPreviewReference
        let links = buttons(spotifyURL: music?.spotifyURL)
        ArtistDetailLinksPanel(
            hasLinks: music != nil || !links.isEmpty, showsPreview: reference != nil,
            appleMusic: music?.appleMusicURL.flatMap(URL.init(string:)).map { url in
                ArtistDetailLinkButton(id: "appleMusic", label: Text("Apple Music"), icon: Image(systemName: "music.note")) {
                    openPreferInstalledApp(url)
                }
            }, links: links, attribution: Text("artist.preview.attribution"), topPadding: topPadding
        ) {
            if let reference {
                ArtistAppleMusicPreviewButton(player: previewPlayer, reference: reference)
            }
        }
    }
}
