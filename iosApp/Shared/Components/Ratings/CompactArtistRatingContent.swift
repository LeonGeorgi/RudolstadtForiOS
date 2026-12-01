import SwiftUI

struct CompactArtistRatingContent: View {
    enum Style {
        case inline
        case imageOverlay
    }

    let rating: Int
    let iconName: String?
    var style: Style = .inline
    var negativeColor: Color = .secondary
    var negativeShadowColor: Color? = nil
    var negativeShadowRadius: CGFloat? = nil
    var negativeShadowY: CGFloat? = nil

    var fallbackPositiveIcon = "heart.fill"

    var body: some View {
        if rating < 0 {
            symbolContent(iconName: iconName ?? "hand.thumbsdown.fill")
                .accessibilityLabel(Text("Negative rating"))
                .shadow(color: shadowColor, radius: shadowRadius, y: shadowY)
        } else if rating > 0 {
            ratingContent(iconName: iconName ?? fallbackPositiveIcon)
                .accessibilityLabel(Text("\(rating) artist rating"))
        } else {
            EmptyView()
        }
    }

    private func ratingContent(iconName: String) -> some View {
        CompactRatingGlyph(
            rating: rating,
            iconName: iconName,
            color: ratingColor,
            size: glyphSize,
            spread: glyphSpread
        )
        .shadow(color: shadowColor, radius: shadowRadius, y: shadowY)
    }

    private func symbolContent(iconName: String) -> some View {
        Image(systemName: iconName)
            .font(.system(size: glyphSize, weight: .bold))
            .foregroundStyle(ratingColor)
            .shadow(color: shadowColor, radius: shadowRadius, y: shadowY)
    }

    private var ratingColor: Color {
        rating > 0 ? .red : negativeColor
    }

    private var glyphSize: CGFloat {
        switch style {
        case .inline:
            return 13
        case .imageOverlay:
            return 17
        }
    }

    private var glyphSpread: CGFloat {
        switch style {
        case .inline:
            return 4
        case .imageOverlay:
            return 5
        }
    }

    private var shadowColor: Color {
        if rating < 0, let negativeShadowColor {
            return negativeShadowColor
        }

        return style == .imageOverlay
            ? Color.black.opacity(0.32)
            : Color.black.opacity(0.12)
    }

    private var shadowRadius: CGFloat {
        if rating < 0, let negativeShadowRadius {
            return negativeShadowRadius
        }

        return style == .imageOverlay ? 5 : 2
    }

    private var shadowY: CGFloat {
        if rating < 0, let negativeShadowY {
            return negativeShadowY
        }

        return style == .imageOverlay ? 2 : 1
    }
}

