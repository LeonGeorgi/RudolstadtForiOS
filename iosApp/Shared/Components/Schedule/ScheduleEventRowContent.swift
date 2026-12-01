import SwiftUI

struct ScheduleEventRowContent<Artwork: View, Accessories: View>: View {
    let time: String
    let title: String
    let stage: String
    let tag: String?
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let accessories: () -> Accessories

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            accessibilityLayout
        } else {
            standardLayout
        }
    }

    private var standardLayout: some View {
        FestivalListRow(hasThirdLine: true) {
            artwork()
        } content: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(time)
                    .font(FestivalListRowStyle.timeFont)
                    .monospacedDigit()
                    .layoutPriority(1)

                if let tag {
                    Text(tag.uppercased())
                        .font(FestivalListRowStyle.tagFont)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            FestivalListRowTitle(title, lineLimit: 1)

            Text(stage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .allowsTightening(true)
        } accessories: {
            accessories()
        }
    }

    private var accessibilityLayout: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                if let tag {
                    Text(tag.uppercased())
                        .font(FestivalListRowStyle.tagFont)
                        .foregroundStyle(.secondary)
                }

                FestivalListRowTitle(title)

                VStack(alignment: .leading, spacing: 4) {
                    Text(time)
                        .font(FestivalListRowStyle.timeFont)
                        .monospacedDigit()

                    Text(stage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: FestivalListRowStyle.columnSpacing) {
                artwork()

                Spacer()
                accessories()
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}
