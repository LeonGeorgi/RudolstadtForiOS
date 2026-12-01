import SwiftUI

struct StageDetailMapButton<Preview: View>: View {
    let label: Text
    let action: () -> Void
    @ViewBuilder let preview: () -> Preview

    var body: some View {
        Button(action: action, label: preview).buttonStyle(.plain).accessibilityLabel(label)
    }
}

/// Scroll geometry stays inside this view; only title visibility is sent back to the screen.
struct StageDetailMap<Preview: View, Tags: View>: View {
    let title: String
    let usesEdgeToEdgeHero: Bool
    let attributionInset: CGFloat
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let preview: (CGFloat) -> Preview
    @ViewBuilder let tags: () -> Tags
    @Environment(\.colorScheme) private var colorScheme

    @ViewBuilder
    var body: some View {
        if usesEdgeToEdgeHero {
            GeometryReader { proxy in
                let scrollOffset = max(-scrollMinY(proxy), 0)
                preview(scrollOffset).allowsHitTesting(false)
                    .frame(width: proxy.size.width, height: proxy.size.width)
                    .overlay {
                        if attributionInset > 0 {
                            LinearGradient(colors: [.clear, .black.opacity(0.68), .clear],
                                           startPoint: .center, endPoint: .bottom)
                                .padding(.bottom, attributionInset)
                                .accessibilityHidden(true).allowsHitTesting(false)
                        } else {
                            DetailHeroScrim()
                        }
                    }
                    .overlay(alignment: .bottomLeading) {
                        DetailHeroHeader(title: title, onTitleVisibilityChange: onTitleVisibilityChange, tags: tags)
                            .allowsHitTesting(false)
                            .padding(.horizontal, 16)
                            .padding(.bottom, max(20, attributionInset + 8))
                            .modifier(DetailHeroIdentityFade(scrollOffset: scrollOffset, heroHeight: proxy.size.height))
                    }
            }
            .aspectRatio(1, contentMode: .fit).contentShape(Rectangle())
        } else {
            preview(0).allowsHitTesting(false)
                .aspectRatio(4.0 / 3.0, contentMode: .fit).frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(colorScheme == .dark ? .white.opacity(0.22) : .black.opacity(0.15), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .padding(.horizontal, 56)
        }
    }

    private func scrollMinY(_ proxy: GeometryProxy) -> CGFloat {
        if #available(iOS 17.0, macOS 14.0, *) { return proxy.frame(in: .scrollView(axis: .vertical)).minY }
        return 0
    }
}

enum StageMapPreviewState { case empty, loading, ready, unavailable }

/// Snapshot loading and caching belong to the app. Only their visual state is shared.
struct StageMapPreviewSurface<Snapshot: View>: View {
    let state: StageMapPreviewState
    @ViewBuilder let snapshot: () -> Snapshot

    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            switch state {
            case .ready: snapshot()
            case .loading: ProgressView()
            case .unavailable: Image(systemName: "map").font(.title2).foregroundStyle(.secondary)
            case .empty: EmptyView()
            }
        }
    }
}
