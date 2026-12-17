import SwiftUI

struct DetailHeroLayout: DynamicProperty {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @MainActor private var isPhone: Bool {
        #if canImport(UIKit)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        false
        #endif
    }

    @MainActor var usesEdgeToEdgeHero: Bool {
        isPhone && horizontal == .compact && vertical == .regular && !dynamicTypeSize.isAccessibilitySize
    }

    @MainActor var allowsColumns: Bool { isPhone && vertical == .compact }
    var horizontalMargin: CGFloat { horizontal == .regular ? 24 : 16 }
}

extension GeometryProxy {
    var detailScrollMinY: CGFloat {
        if #available(iOS 17.0, macOS 14.0, *) { return frame(in: .scrollView(axis: .vertical)).minY }
        return 0
    }
}

extension View {
    @ViewBuilder
    func onDetailTitleVisibilityChange(_ action: @escaping (Bool) -> Void) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            onScrollVisibilityChange(threshold: 0.1, action)
        } else {
            self
        }
    }
}

struct DetailHeroScrim: View {
    var body: some View {
        LinearGradient(
            colors: [.clear, .black.opacity(0.68)], startPoint: .center, endPoint: .bottom
        )
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct DetailHeroIdentityFade: ViewModifier {
    let scrollOffset: CGFloat
    let heroHeight: CGFloat

    private var opacity: Double {
        guard heroHeight > 0 else { return 1 }
        let fadeStart = heroHeight * 0.25
        let fadeEnd = heroHeight * 0.70
        let progress = (scrollOffset - fadeStart) / (fadeEnd - fadeStart)
        return Double(1 - min(max(progress, 0), 1))
    }

    func body(content: Content) -> some View {
        let opacity = self.opacity
        return content
            .opacity(opacity)
            .allowsHitTesting(opacity > 0.01)
            .accessibilityHidden(opacity <= 0.01)
    }
}

struct DetailHeroHeader<Tags: View>: View {
    let title: String
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let tags: Tags

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            tags
            titleLabel.onDetailTitleVisibilityChange(onTitleVisibilityChange).allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    private var titleLabel: some View {
        Text(title)
            .font(.largeTitle.bold())
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .lineLimit(3)
            .accessibilityHeading(.h1)
    }
}
