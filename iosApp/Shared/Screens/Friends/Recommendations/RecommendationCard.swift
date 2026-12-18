import SwiftUI

enum RecommendationPlacement { case grid, carousel }

struct RecommendationCard<Artwork: View, Activity: View>: View {
    let title: String
    let placement: RecommendationPlacement
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let activity: () -> Activity

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 16
    @ScaledMetric(relativeTo: .subheadline) private var titleLineHeight: CGFloat = 20

    private var shadowOpacity: Double {
        switch placement {
        case .grid: colorScheme == .dark ? 0.24 : 0.08
        case .carousel: colorScheme == .dark ? 0.28 : 0.10
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let carousel = placement == .carousel
        VStack(spacing: 0) {
            Color.clear.aspectRatio(1, contentMode: .fit)
            switch placement {
            case .grid:
                VStack(alignment: .leading, spacing: 8) {
                    Text(title).font(.system(size: titleSize, weight: .semibold)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    activity()
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(12)
            case .carousel:
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        .frame(maxWidth: .infinity, minHeight: titleLineHeight, alignment: .leading)
                    activity()
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
            }
        }
        .background { artwork() }.clipShape(shape)
        .shadow(color: .black.opacity(shadowOpacity), radius: carousel ? 18 : 10, x: 0, y: carousel ? 6 : 3)
        .contentShape(shape).accessibilityElement(children: .combine)
    }
}
