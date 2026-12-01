import SwiftUI

enum ArtistDetailImagePresentation {
    case inset, column, edgeToEdgeParallax
}

struct ArtistDetailArtwork<ImageContent: View>: View {
    let presentation: ArtistDetailImagePresentation
    let borderColor: Color
    let isCompactHeight: Bool
    @ViewBuilder let image: (CGSize?) -> ImageContent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ViewBuilder
    var body: some View {
        switch presentation {
        case .inset:
            roundedImage
                .aspectRatio(ArtistDetailArtworkLayout.insetAspectRatio, contentMode: .fit)
                .frame(maxWidth: isCompactHeight ? 220 : 480)
                .frame(maxWidth: .infinity)
                .padding(
                    .horizontal,
                    dynamicTypeSize.isAccessibilitySize ? 16 : 24
                )
        case .column:
            roundedImage
                .aspectRatio(ArtistDetailArtworkLayout.insetAspectRatio, contentMode: .fit)
        case .edgeToEdgeParallax:
            parallaxImage
        }
    }

    private var roundedImage: some View {
        imageContent()
            .clipShape(
                RoundedRectangle(
                    cornerRadius: ArtistDetailArtworkLayout.insetCornerRadius,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: ArtistDetailArtworkLayout.insetCornerRadius,
                    style: .continuous
                )
                .stroke(borderColor, lineWidth: 0.5)
            }
    }

    private var parallaxImage: some View {
        GeometryReader { proxy in
            let minY = scrollOffset(in: proxy)
            let baseHeight = proxy.size.width / ArtistDetailArtworkLayout.edgeToEdgeAspectRatio
            let stretch = reduceMotion ? 0 : max(minY, 0)
            let parallaxOffset =
                reduceMotion
                ? 0
                : (minY > 0 ? -minY : -minY * ArtistDetailArtworkLayout.parallaxFactor)

            imageContent(decodingSize: CGSize(width: proxy.size.width, height: baseHeight))
                .frame(
                    width: proxy.size.width,
                    height: baseHeight + stretch
                )
                .offset(y: parallaxOffset)
        }
        .aspectRatio(ArtistDetailArtworkLayout.edgeToEdgeAspectRatio, contentMode: .fit)
    }

    private func imageContent(decodingSize: CGSize? = nil) -> some View {
        Color.secondary.opacity(0.12)
            .overlay {
                image(decodingSize)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            }
    }

    private func scrollOffset(in proxy: GeometryProxy) -> CGFloat {
        if #available(iOS 17.0, macOS 14.0, *) { return proxy.frame(in: .scrollView(axis: .vertical)).minY }
        return 0
    }
}

private enum ArtistDetailArtworkLayout {
    static let insetAspectRatio = 8.0 / 7.0
    static let edgeToEdgeAspectRatio = 1.0
    static let insetCornerRadius: CGFloat = 18
    static let parallaxFactor = 0.25
}
