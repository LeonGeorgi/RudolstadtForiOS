import SwiftUI

struct ArtistListRowImage: View {
    let artist: Artist
    var loadingStyle: ArtistImageLoadingStyle = .standard

    var body: some View {
        ArtistImageView(artist: artist, fullImage: false, loadingStyle: loadingStyle)
            .frame(
                width: FestivalListRowStyle.imageWidth,
                height: FestivalListRowStyle.imageHeight
            )
            .clipShape(
                RoundedRectangle(
                    cornerRadius: FestivalListRowStyle.imageCornerRadius,
                    style: .continuous
                )
            )
            .accessibilityHidden(true)
    }
}
