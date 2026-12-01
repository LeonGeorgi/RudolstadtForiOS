import SwiftUI

struct RatingTriggerControlLabel: View {
    let rating: Int
    let positiveIcon: String
    let alternativeIcon: String?
    var buttonSize: CGFloat = 50
    var iconSize: CGFloat = 24
    var iconSpread: CGFloat = 6

    var body: some View {
        glyph
            .frame(width: buttonSize, height: buttonSize)
            .contentShape(Circle())
            .background(rating == 0 ? Color.black.opacity(0.65) : Color.red, in: Circle())
            .foregroundStyle(.white)
    }

    @ViewBuilder
    private var glyph: some View {
        if rating >= 0 && positiveIcon == "heart.fill" {
            AnimatedRatingHeartGlyph(
                rating: rating,
                color: .white,
                size: iconSize,
                spread: iconSpread
            )
        } else if rating > 0 {
            CompactRatingGlyph(
                rating: rating,
                iconName: positiveIcon,
                color: .white,
                size: iconSize,
                spread: iconSpread,
                haloColor: .red
            )
        } else if let alternativeIcon {
            Image(systemName: alternativeIcon)
                .font(.system(size: iconSize, weight: .semibold))
        } else {
            Image(
                systemName: RatingPositivePicker.baseSymbolName(
                    for: positiveIcon
                )
            )
            .font(.system(size: iconSize, weight: .semibold))
        }
    }

}

struct AnimatedRatingHeartGlyph: View {
    private struct Placement {
        let scale: CGFloat
        var x: CGFloat = 0
        var y: CGFloat = 0
        var isVisible = true
    }

    // Centers and scales in the assets' 24-point viewport, ordered core, right, left.
    private static let placements: [[Placement]] = [
        [
            Placement(scale: 0.82, isVisible: false),
            Placement(scale: 0.38, isVisible: false),
            Placement(scale: 0.38, isVisible: false),
        ],
        [
            Placement(scale: 1),
            Placement(scale: 0.38, isVisible: false),
            Placement(scale: 0.38, isVisible: false),
        ],
        [
            Placement(scale: 0.78 / 1.35, x: -5.525, y: 2.5),
            Placement(scale: 0.78 / 1.35, x: 5.525, y: -2.5),
            Placement(scale: 0.38, x: -5.525, y: 2.5, isVisible: false),
        ],
        [
            Placement(scale: 0.67 / 1.35, y: 6.56667),
            Placement(scale: 0.67 / 1.35, x: 5.9, y: -3.28333),
            Placement(scale: 0.67 / 1.35, x: -5.9, y: -3.28333),
        ],
    ]

    let rating: Int
    let color: Color
    let size: CGFloat
    let spread: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let rating = min(max(self.rating, 0), 3)
        let placements = Self.placements[rating]
        let artworkSize = size + spread * 2
        let unit = artworkSize / 24
        let isEmpty = rating == 0

        ZStack {
            Image(systemName: "heart")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(color)
                .opacity(isEmpty ? 1 : 0)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.135), value: isEmpty)

            ForEach(placements.indices, id: \.self) { index in
                let placement = placements[index]
                let revealDelay = placement.isVisible ? Double(index) * 0.016 : 0

                RatingHeartGlyph(rating: 1, color: color)
                    .frame(width: artworkSize, height: artworkSize)
                    .opacity(placement.isVisible ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.135).delay(revealDelay),
                        value: placement.isVisible
                    )
                    .scaleEffect(placement.scale)
                    .offset(x: placement.x * unit, y: placement.y * unit)
            }
        }
        .animation(
            reduceMotion ? nil : .timingCurve(0.21, 0.76, 0.27, 1, duration: 0.285),
            value: rating
        )
    }
}

