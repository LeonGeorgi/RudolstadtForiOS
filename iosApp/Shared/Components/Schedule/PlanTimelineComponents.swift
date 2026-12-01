import SwiftUI

enum PlanTimelineLayout {
    static let contentInset: CGFloat = 8
    static let imageSize: CGFloat = 48
    static let imageRadius: CGFloat = 8
    static let cardRadius = imageRadius + contentInset
    static let concertHeight: CGFloat = 56
    static let recommendationHeight = imageSize + contentInset * 2
    static let sectionSpacing: CGFloat = 8
    static let timelineGutter: CGFloat = 32
    static let pauseHeight: CGFloat = 24
    static let rowInset: CGFloat = 4
    static let trailingControlSize: CGFloat = 44
    static let trailingControlOffset: CGFloat = 2
}

enum PlanConcertAlignment: AlignmentID {
    static let value = VerticalAlignment(Self.self)

    static func defaultValue(in context: ViewDimensions) -> CGFloat {
        context[VerticalAlignment.center]
    }
}

enum PlanTimelineMarker {
    case none, walk
    case concert(conflict: Bool, recommended: Bool)

    var isWalking: Bool {
        if case .walk = self { return true }
        return false
    }

    var isConflict: Bool {
        if case .concert(conflict: true, recommended: _) = self { return true }
        return false
    }

    var isRecommendation: Bool {
        if case .concert(conflict: _, recommended: true) = self { return true }
        return false
    }
}

struct PlanTimelineRow<Content: View>: View {
    let time: String?
    let marker: PlanTimelineMarker
    let backgroundColor: Color
    let timeWidth: CGFloat
    let isConcert: Bool
    let isPause: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: rowAlignment, spacing: 0) {
            Group {
                if let time {
                    Text(time)
                        .font(.callout)
                        .monospacedDigit()
                        .foregroundStyle(
                            marker.isConflict
                                ? .red
                                : isConcert && !marker.isRecommendation ? .primary : .secondary)
                } else {
                    Color.clear.frame(height: 0)
                }
            }
            .frame(width: timeWidth, alignment: .trailing)
            .alignmentGuide(PlanConcertAlignment.value) { $0[VerticalAlignment.center] }
            .overlay(alignment: .trailing) {
                timelineMarker
                    .frame(width: PlanTimelineLayout.timelineGutter, height: 20)
                    .offset(x: PlanTimelineLayout.timelineGutter)
                    .accessibilityHidden(true)
            }
            .accessibilityHidden(isConcert)
            Color.clear.frame(width: PlanTimelineLayout.timelineGutter, height: 0)
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
        .background {
            GeometryReader { proxy in
                Path { path in
                    let x = timeWidth + PlanTimelineLayout.timelineGutter / 2
                    if isPause {
                        let center = proxy.size.height / 2
                        for offset in [CGFloat(-3.5), CGFloat(3.5)] {
                            path.move(to: CGPoint(x: x - 5, y: center + offset + 2))
                            path.addLine(to: CGPoint(x: x + 5, y: center + offset - 2))
                        }
                    } else {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                    }
                }
                .stroke(
                    Color.gray.opacity(0.5),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                )
            }
            .accessibilityHidden(true)
        }
    }

    private var rowAlignment: VerticalAlignment {
        if isConcert { return PlanConcertAlignment.value }
        return marker.isWalking ? .center : .top
    }

    @ViewBuilder
    private var timelineMarker: some View {
        switch marker {
        case .none:
            EmptyView()
        case .walk:
            Image(systemName: "figure.walk")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 20)
                .background(backgroundColor, in: Circle())
        case .concert:
            Circle().fill(.secondary).frame(width: 6, height: 6)
        }
    }
}
