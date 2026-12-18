import SwiftUI

struct ConcertRow<Artwork: View, Accessories: View>: View {
    let time: String
    let title: String
    var stage: String? = nil
    let tag: String?
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let accessories: () -> Accessories
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let stage, dynamicTypeSize.isAccessibilitySize {
            accessibilityLayout(stage: stage)
        } else {
            FestivalListRow(hasThirdLine: stage != nil) {
                artwork()
            } content: {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: FestivalListRowStyle.twoLineSpacing) { timeAndTag }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) { timeAndTag }
                }
                FestivalListRowTitle(title, lineLimit: 1)
                if let stage {
                    Text(stage).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).allowsTightening(true)
                }
            } accessories: {
                accessories()
            }
        }
    }

    @ViewBuilder private var timeAndTag: some View {
        Text(time).font(FestivalListRowStyle.timeFont).monospacedDigit()
            .lineLimit(stage == nil && !dynamicTypeSize.isAccessibilitySize ? 1 : nil).layoutPriority(1)
        if let tag {
            Text(tag.uppercased()).font(FestivalListRowStyle.tagFont).foregroundStyle(.secondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
        }
    }

    private func accessibilityLayout(stage: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                if let tag {
                    Text(tag.uppercased()).font(FestivalListRowStyle.tagFont).foregroundStyle(.secondary)
                }

                FestivalListRowTitle(title)

                VStack(alignment: .leading, spacing: 4) {
                    Text(time).font(FestivalListRowStyle.timeFont).monospacedDigit()

                    Text(stage).font(.subheadline).foregroundStyle(.secondary)
                }
            }

            HStack(spacing: FestivalListRowStyle.columnSpacing) {
                artwork()

                Spacer()
                accessories()
            }
        }
    }
}
