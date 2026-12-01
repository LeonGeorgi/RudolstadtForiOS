import SwiftUI

struct PlanConcertContent<ImageContent: View>: View {
    let title: String
    let stage: String
    let isSaved: Bool
    let accent: Color
    let suggestionLabel: Text
    @ViewBuilder let image: () -> ImageContent
    @Environment(\.dynamicTypeSize) private var dynamicType

    private var textLeading: Font.Leading {
        isSaved || dynamicType.isAccessibilitySize ? .standard : .tight
    }

    var body: some View {
        HStack(spacing: 12) {
            if !dynamicType.isAccessibilitySize {
                image()
                    .frame(width: PlanTimelineLayout.imageSize, height: PlanTimelineLayout.imageSize)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: PlanTimelineLayout.imageRadius, style: .circular)
                    )
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: isSaved || dynamicType.isAccessibilitySize ? 4 : 0.5) {
                if !isSaved {
                    suggestionLabel
                        .font(.caption2.weight(.medium).leading(textLeading))
                        .foregroundStyle(accent)
                }
                Text(title)
                    .font(.callout.weight(.medium).leading(textLeading))
                    .foregroundStyle(.primary)
                    .alignmentGuide(PlanConcertAlignment.value) { $0[VerticalAlignment.center] }
                Text(stage)
                    .font(.footnote.leading(textLeading))
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, PlanTimelineLayout.rowInset)
        .padding(.vertical, isSaved ? PlanTimelineLayout.rowInset : PlanTimelineLayout.contentInset)
        .frame(
            minHeight: isSaved
                ? PlanTimelineLayout.concertHeight : PlanTimelineLayout.recommendationHeight
        )
        .contentShape(Rectangle())
    }
}
