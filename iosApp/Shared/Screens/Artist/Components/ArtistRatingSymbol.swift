import SwiftUI

struct ArtistRatingSymbol: View {
    let rating: Int
    let iconName: String?

    var body: some View {
        if rating < 0 {
            Image(systemName: iconName ?? "hand.thumbsdown.fill")
        } else if rating == 0 {
            // return empty view
            EmptyView()
        } else {
            RatingSymbol(rating: rating)
        }
    }
}

struct CompactArtistRatingSymbol: View {
    typealias Style = CompactArtistRatingContent.Style
    let rating: Int
    let iconName: String?
    var style: Style = .inline
    var negativeColor: Color = .secondary
    var negativeShadowColor: Color? = nil
    var negativeShadowRadius: CGFloat? = nil
    var negativeShadowY: CGFloat? = nil
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        CompactArtistRatingContent(rating: rating, iconName: iconName, style: style,
            negativeColor: negativeColor, negativeShadowColor: negativeShadowColor,
            negativeShadowRadius: negativeShadowRadius, negativeShadowY: negativeShadowY,
            fallbackPositiveIcon: settings.likeIcon)
    }
}

#if DEBUG
private struct ArtistRatingSymbolPreviewBounds: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(width: 34, height: 34)
            .overlay {
                Rectangle()
                    .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.5)
            }
            .overlay {
                Circle()
                    .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.5)
            }
    }
}

private extension View {
    func artistRatingSymbolPreviewBounds() -> some View {
        modifier(ArtistRatingSymbolPreviewBounds())
    }
}

private struct ArtistRatingSymbolPreviewRow<Content: View>: View {
    let title: String
    let content: () -> Content

    var body: some View {
        HStack(spacing: 14) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .trailing)

            content()
                .foregroundStyle(.secondary)
                .artistRatingSymbolPreviewBounds()
        }
    }
}

private struct ArtistRatingSymbolPreviewShowcase: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            GroupBox("ArtistRatingSymbol") {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(-1...4, id: \.self) { rating in
                        ArtistRatingSymbolPreviewRow(title: "rating \(rating)") {
                            ArtistRatingSymbol(
                                rating: rating,
                                iconName: rating < 0
                                    ? "questionmark.circle.fill"
                                    : nil
                            )
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            GroupBox("CompactArtistRatingSymbol") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 18) {
                        ForEach(-1...4, id: \.self) { rating in
                            CompactArtistRatingSymbol(
                                rating: rating,
                                iconName: rating < 0
                                    ? "hand.thumbsdown.fill"
                                    : nil
                            )
                            .artistRatingSymbolPreviewBounds()
                        }
                    }

                    HStack(spacing: 18) {
                        ForEach(-1...4, id: \.self) { rating in
                            CompactArtistRatingSymbol(
                                rating: rating,
                                iconName: rating < 0
                                    ? "questionmark.circle.fill"
                                    : nil,
                                style: .imageOverlay
                            )
                            .artistRatingSymbolPreviewBounds()
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
    }
}

struct ArtistRatingSymbol_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        ArtistRatingSymbolPreviewShowcase()
            .environmentObject(UserSettings())
            .previewLayout(.sizeThatFits)
    }
}
#endif
