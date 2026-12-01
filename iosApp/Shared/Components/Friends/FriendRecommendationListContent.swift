import SwiftUI

@available(macOS 13.0, *)
struct FriendRecommendationListContent<Item: Identifiable, Card: View>: View {
    let items: [Item]
    @ViewBuilder let card: (Item) -> Card

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            if items.isEmpty {
                Text("friends.ui.recommendations.empty")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(24)
            } else {
                FriendRecommendationGridLayout(
                    columnCount: dynamicTypeSize.isAccessibilitySize ? 1 : 2
                ) {
                    ForEach(items) { item in
                        card(item)
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("friend-recommendation-\(item.id)")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        #if os(iOS)
        .background(Color(uiColor: .systemGroupedBackground))
        #else
        .background(Color(nsColor: .windowBackgroundColor))
        #endif
    }
}

@available(macOS 13.0, *)
struct FriendRecommendationGridLayout: Layout {
    var columnCount = 2
    var spacing: CGFloat = 12

    func sizeThatFits(
        proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) -> CGSize {
        let idealWidth = CGFloat(max(1, columnCount)) * 175
            + CGFloat(max(0, columnCount - 1)) * spacing
        let width = proposal.width.flatMap { $0.isFinite ? max(0, $0) : nil } ?? idealWidth
        let frames = measuredFrames(width: width, subviews: subviews)
        return CGSize(width: width, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        let frames = measuredFrames(width: bounds.width, subviews: subviews)
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func measuredFrames(width: CGFloat, subviews: Subviews) -> [CGRect] {
        let proposal = ProposedViewSize(width: columnWidth(in: width), height: nil)
        return frames(width: width, heights: subviews.map { $0.sizeThatFits(proposal).height })
    }

    func frames(width: CGFloat, heights: [CGFloat]) -> [CGRect] {
        let itemWidth = columnWidth(in: width)
        var nextY = Array(repeating: CGFloat.zero, count: max(1, columnCount))
        return heights.map { height in
            let column = nextY.indices.min { nextY[$0] < nextY[$1] } ?? 0
            let frame = CGRect(
                x: CGFloat(column) * (itemWidth + spacing), y: nextY[column],
                width: itemWidth, height: height
            )
            nextY[column] = frame.maxY + spacing
            return frame
        }
    }

    private func columnWidth(in width: CGFloat) -> CGFloat {
        max(0, (width - CGFloat(max(0, columnCount - 1)) * spacing)
            / CGFloat(max(1, columnCount)))
    }
}
