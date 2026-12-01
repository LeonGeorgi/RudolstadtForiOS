import SwiftUI

struct RecommendationArtwork<ImageContent: View>: View {
    let upperColors: [Color]?
    let lowerColors: [Color]?
    @ViewBuilder let image: () -> ImageContent

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack(alignment: .top) {
                surface
                    .frame(height: max(0, height - width * 0.9) * 16 / 13)
                    .offset(y: width * 0.9)

                image()
                    .frame(width: width, height: width)
                    .clipped()
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: 0.9),
                                .init(color: .clear, location: 1),
                            ], startPoint: .top, endPoint: .bottom)
                    }

                LinearGradient(
                    stops: RecommendationArtworkStyle.readabilityStops,
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: max(0, height - width * 5 / 6))
                .offset(y: width * 5 / 6)
            }
            .frame(width: width, height: height, alignment: .top)
            .clipped()
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var surface: some View {
        if let upperColors, let lowerColors {
            horizontalGradient(lowerColors)
                .overlay {
                    horizontalGradient(upperColors)
                        .mask {
                            LinearGradient(
                                colors: [.black, .clear],
                                startPoint: .top, endPoint: .bottom)
                        }
                }
        } else {
            Color(white: 0.4)
        }
    }

    private func horizontalGradient(_ colors: [Color]) -> LinearGradient {
        LinearGradient(
            colors: colors,
            startPoint: .leading, endPoint: .trailing)
    }
}

private enum RecommendationArtworkStyle {
    static let readabilityStops: [Gradient.Stop] = [
        0, 6, 13, 19, 25, 23, 26, 29, 32, 36, 39, 42, 45, 49, 52, 55,
        57, 60, 62, 64, 66, 68, 70, 72, 73, 74, 75, 75, 75, 75, 75,
    ].enumerated().map { index, alpha in
        .init(color: .black.opacity(Double(alpha) / 255), location: Double(index) / 30)
    }

}
