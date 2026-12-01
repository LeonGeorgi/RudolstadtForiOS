import SwiftUI

struct RecommendationCard<Artwork: View, Activity: View>: View {
    let title: String
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let activity: () -> Activity

    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 16

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.aspectRatio(1, contentMode: .fit)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: titleSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                activity()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .background {
            artwork()
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(
            color: .black.opacity(colorScheme == .dark ? 0.24 : 0.08),
            radius: 10, x: 0, y: 3
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
