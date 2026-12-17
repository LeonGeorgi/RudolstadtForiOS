import SwiftUI

struct ArtistDetailEventRow<Content: View>: View {
    let isHighlighted: Bool
    let horizontalHighlightBleed: CGFloat
    let highlightColor: Color
    let separatorColor: Color
    let timeBadgeSize: CGFloat
    let showsDivider: Bool
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            content()
                .padding(
                    .vertical,
                    dynamicTypeSize.isAccessibilitySize ? 10 : 4
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    if isHighlighted {
                        highlightColor
                            .opacity(0.10)
                            .padding(.horizontal, -horizontalHighlightBleed)
                    }
                }
                .accessibilityAddTraits(isHighlighted ? .isSelected : [])

            if showsDivider {
                Divider()
                    .overlay(separatorColor)
                    .padding(
                        .leading,
                        timeBadgeSize > 0 ? timeBadgeSize + FestivalListRowStyle.columnSpacing : 0
                    )
            }
        }
    }
}

struct ArtistDetailSimilarSection<Rows: View>: View {
    let title: Text
    @ViewBuilder let rows: () -> Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title.font(.title2.bold()).accessibilityHeading(.h2)
            rows()
        }
    }
}

struct ArtistDetailSectionLabel: View {
    let title: Text

    var body: some View {
        title.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
    }
}
