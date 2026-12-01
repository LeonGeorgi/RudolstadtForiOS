import SwiftUI

/// Shared count, heart selection and placement; callers retain their original symbol styling.
struct RatingGlyphs<Heart: View, Symbol: View>: View {
    let rating: Int
    let iconName: String
    let spread: CGFloat
    let heart: (Int) -> Heart
    let symbol: (Int) -> Symbol

    private var visibleRating: Int { min(max(rating, 0), 3) }

    var body: some View {
        Group {
            if iconName == "heart.fill", visibleRating > 0 {
                heart(visibleRating)
            } else {
                ZStack {
                    ForEach(0..<visibleRating, id: \.self) { index in
                        symbol(visibleRating)
                            .offset(offset(for: index))
                            .zIndex(Double(index))
                    }
                }
            }
        }
    }

    private func offset(for index: Int) -> CGSize {
        guard visibleRating > 1 else { return .zero }
        let angle = angle(for: index) * .pi / 180
        return CGSize(width: cos(angle) * spread, height: sin(angle) * spread)
    }

    private func angle(for index: Int) -> CGFloat {
        switch visibleRating {
        case 2: return [210, 30][index]
        case 3: return [135, 255, 15][index]
        default: return 0
        }
    }
}

struct RatingHeartGlyph: View {
    let rating: Int
    let color: Color

    private var assetName: String {
        "rating-heart-\(min(max(rating, 1), 3))"
    }

    var body: some View {
        Image(assetName)
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .foregroundStyle(color)
    }
}

struct CompactRatingGlyph: View {
    let rating: Int
    let iconName: String
    var color: Color
    var size: CGFloat
    var spread: CGFloat
    var haloColor: Color = .white

    var body: some View {
        RatingGlyphs(
            rating: rating, iconName: iconName, spread: spread,
            heart: { count in RatingHeartGlyph(rating: count, color: color) },
            symbol: { count in symbol(for: count) }
        )
        .frame(width: size + spread * 2, height: size + spread * 2)
    }

    private func symbol(for count: Int) -> some View {
        let glyphSize: CGFloat
        switch count {
        case 1: glyphSize = size
        case 2: glyphSize = size * 0.82
        default: glyphSize = size * 0.72
        }
        return ZStack {
            Image(systemName: iconName)
                .font(.system(size: glyphSize * 1.22, weight: .bold))
                .foregroundStyle(haloColor)

            Image(systemName: iconName)
                .font(.system(size: glyphSize, weight: .bold))
                .foregroundStyle(color)
        }
    }
}
