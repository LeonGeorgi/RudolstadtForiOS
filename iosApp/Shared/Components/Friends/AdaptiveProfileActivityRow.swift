import SwiftUI

struct AdaptiveProfileActivityRow: View {
    let contributions: [ProfileActivityEntry]
    let backgroundColor: Color
    let accessibilityText: String

    private let badgeDiameter: CGFloat = 24
    private let badgeSpacing: CGFloat = -2

    var body: some View {
        if let first = contributions.first {
            let otherActivityIndex = contributions.firstIndex { $0.isSavedEvent != first.isSavedEvent }
            // Reserve a single line, including the counter at larger Dynamic Type sizes.
            counter(1)
                .hidden()
                .frame(maxWidth: .infinity, minHeight: badgeDiameter)
                .overlay {
                    GeometryReader { geometry in
                        let capacity = Int(
                            (geometry.size.width + badgeSpacing) / (badgeDiameter + badgeSpacing)
                        )
                        let maximum = min(contributions.count, max(0, capacity))
                        fittingBadges(maximum: maximum, otherActivityIndex: otherActivityIndex)
                            .frame(maxHeight: .infinity)
                    }
                }
                .padding([.bottom, .trailing], 2)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(accessibilityText))
        }
    }

    @ViewBuilder
    private func fittingBadges(maximum: Int, otherActivityIndex: Int?) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            ViewThatFits(in: .horizontal) {
                ForEach((0...maximum).reversed(), id: \.self) { count in
                    badgeRow(visibleCount: count, otherActivityIndex: otherActivityIndex)
                }
            }
        } else {
            // Allow room for the text counter on older Mac versions.
            badgeRow(visibleCount: max(0, maximum - 1), otherActivityIndex: otherActivityIndex)
        }
    }

    private func badgeRow(visibleCount: Int, otherActivityIndex: Int?) -> some View {
        var visible = Array(contributions.prefix(visibleCount))
        // Keep one of each activity visible when the row has room for both.
        if visibleCount > 1, let otherActivityIndex, otherActivityIndex >= visibleCount {
            visible[visibleCount - 1] = contributions[otherActivityIndex]
        }

        return HStack(spacing: 6) {
            if !visible.isEmpty {
                HStack(spacing: badgeSpacing) {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { index, contribution in
                        ProfileActivityBadge(
                            badge: contribution.badge,
                            activity: contribution.activity,
                            style: .detailInline,
                            backgroundColor: backgroundColor, diameter: badgeDiameter
                        )
                        .zIndex(-Double(index))
                    }
                }
            }

            if visibleCount < contributions.count {
                counter(contributions.count - visibleCount)
            }
        }
    }

    private func counter(_ count: Int) -> some View {
        Text("+\(count)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white.opacity(0.9))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}
