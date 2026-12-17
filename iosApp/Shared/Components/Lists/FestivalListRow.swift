import SwiftUI

enum FestivalListRowStyle {
    static let imageWidth: CGFloat = 56
    static let imageHeight: CGFloat = 49
    static let imageCornerRadius: CGFloat = 8
    static let columnSpacing: CGFloat = 12
    static let twoLineSpacing: CGFloat = 4
    static let threeLineSpacing: CGFloat = 2
    static let tagFont: Font = .caption2.weight(.semibold)
    static let timeFont: Font = .subheadline.weight(.medium)
}

/// Shared layout for list rows; grids and timeline blocks have their own layout.
struct FestivalListRow<Leading: View, Content: View, Accessories: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var hasThirdLine = false
    @ViewBuilder let leading: Leading
    @ViewBuilder let content: Content
    @ViewBuilder let accessories: Accessories

    var body: some View {
        HStack(
            alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center,
            spacing: FestivalListRowStyle.columnSpacing
        ) {
            leading

            VStack(
                alignment: .leading,
                spacing: hasThirdLine
                    ? FestivalListRowStyle.threeLineSpacing
                    : FestivalListRowStyle.twoLineSpacing
            ) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if Accessories.self != EmptyView.self {
                HStack(spacing: 8) {
                    accessories
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }
}

extension FestivalListRow where Accessories == EmptyView {
    init(
        hasThirdLine: Bool = false,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder content: () -> Content
    ) {
        self.init(hasThirdLine: hasThirdLine, leading: leading, content: content, accessories: { EmptyView() })
    }
}

struct FestivalListRowTitle: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let title: String
    private let lineLimit: Int

    init(_ title: String, lineLimit: Int = 2) {
        self.title = title
        self.lineLimit = lineLimit
    }

    var body: some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(.primary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : lineLimit)
            .allowsTightening(true)
    }
}
