import SwiftUI

struct RatingSymbol: View {
    let rating: Int
    @EnvironmentObject var settings: UserSettings
    @ScaledMetric(relativeTo: .body) private var circleRadius: CGFloat = 4
    @ScaledMetric(relativeTo: .body) private var stackWidth: CGFloat = 26
    @ScaledMetric(relativeTo: .body) private var stackHeight: CGFloat = 22

    var body: some View {
        if rating <= 0 {
            Text("No Rating")
                .foregroundStyle(.secondary)
        } else {
            RatingGlyphs(
                rating: rating, iconName: settings.likeIcon, spread: circleRadius,
                heart: { count in
                    RatingHeartGlyph(rating: count, color: .red)
                        .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
                },
                symbol: { count in
                    RatingSymbolGlyph(systemName: settings.likeIcon)
                        .scaleEffect(glyphScale(for: count))
                }
            )
            .frame(width: stackWidth, height: stackHeight)
        }
    }

    private func glyphScale(for count: Int) -> CGFloat {
        switch count {
        case 1: return 1
        case 2: return 0.8
        default: return 0.7
        }
    }
}

private struct RatingSymbolGlyph: View {
    let systemName: String

    var body: some View {
        ZStack {
            Image(systemName: systemName)
                .foregroundStyle(.white)
                .scaleEffect(1.22)
                .shadow(color: .black.opacity(0.16), radius: 0.5)

            Image(systemName: systemName)
                .foregroundStyle(.red)
        }
    }
}

#if DEBUG
struct RatingSymbolPreviewRow<Content: View>: View {
    let title: String
    var showsCircle = false
    let content: () -> Content

    var body: some View {
        HStack(spacing: 14) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .trailing)

            content()
                .foregroundStyle(.secondary)
                .ratingSymbolPreviewBounds(showsCircle: showsCircle)
        }
    }
}

private extension View {
    func ratingSymbolPreviewBounds(showsCircle: Bool) -> some View {
        let size: CGFloat = showsCircle ? 34 : 25
        let stroke = Color.secondary.opacity(0.35)
        return frame(width: size, height: size)
            .overlay { Rectangle().strokeBorder(stroke, lineWidth: 0.5) }
            .overlay {
                if showsCircle { Circle().strokeBorder(stroke, lineWidth: 0.5) }
            }
    }
}

struct CompactRatingPreviewRow: View {
    let ratings: [Int]
    let style: CompactArtistRatingSymbol.Style
    var negativeIcon = "hand.thumbsdown.fill"
    var showsCircle = false

    var body: some View {
        HStack(spacing: 18) {
            ForEach(ratings, id: \.self) { rating in
                CompactArtistRatingSymbol(
                    rating: rating, iconName: rating < 0 ? negativeIcon : nil, style: style)
                    .ratingSymbolPreviewBounds(showsCircle: showsCircle)
            }
        }
    }
}

private struct RatingSymbolPreviewShowcase: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            GroupBox("RatingSymbol") {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(0...4, id: \.self) { rating in
                        RatingSymbolPreviewRow(title: "rating \(rating)") {
                            RatingSymbol(rating: rating)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            GroupBox("ArtistRatingSymbol") {
                VStack(alignment: .leading, spacing: 10) {
                    RatingSymbolPreviewRow(title: "negative") {
                        ArtistRatingSymbol(
                            rating: -1,
                            iconName: "questionmark.circle.fill"
                        )
                    }

                    RatingSymbolPreviewRow(title: "positive") {
                        ArtistRatingSymbol(rating: 3, iconName: nil)
                    }
                }
                .padding(.vertical, 4)
            }

            GroupBox("Compact") {
                VStack(alignment: .leading, spacing: 12) {
                    CompactRatingPreviewRow(ratings: [-1, 1, 2, 3], style: .inline)
                    CompactRatingPreviewRow(ratings: [-1, 1, 2, 3], style: .imageOverlay)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }
        }
        .padding()
    }
}

struct RatingSymbol_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        RatingSymbolPreviewShowcase()
            .environmentObject(UserSettings())
            .previewLayout(.sizeThatFits)
    }
}
#endif
