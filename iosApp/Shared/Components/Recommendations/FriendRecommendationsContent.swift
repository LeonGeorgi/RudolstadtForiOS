import SwiftUI

/// A complete recommendations area. Callers supply prepared items and the link/image adapters.
/// The content knows neither festival models nor stores, and does not load or rank recommendations.
struct FriendRecommendationsContent<Item: Identifiable, Header: View, Tile: View>: View {
    let items: [Item]
    let emptyMessage: Text
    @ViewBuilder let header: () -> Header
    @ViewBuilder let tile: (Item) -> Tile

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header()
                .padding(.horizontal, 20)

            if items.isEmpty {
                emptyMessage
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
            } else {
                RecommendationCarousel(items: Array(items.prefix(12)), tile: tile)
            }
        }
    }
}

/// Measuring the scroll viewport only invalidates this local layout, not the data adapter above it.
private struct RecommendationCarousel<Item: Identifiable, Tile: View>: View {
    let items: [Item]
    @ViewBuilder let tile: (Item) -> Tile
    @State private var viewportWidth: CGFloat = 0

    private let tileWidth: CGFloat = 240
    private let horizontalMargin: CGFloat = 20

    @ViewBuilder
    var body: some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            ScrollView(.horizontal) {
                tiles
                    .scrollTargetLayout()
                    .padding(.trailing, max(0, viewportWidth - tileWidth - horizontalMargin * 2))
                    .padding(.bottom, 12)
            }
            .scrollClipDisabled()
            .contentMargins(.horizontal, horizontalMargin, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewportWidth = $0 }
            .scrollIndicators(.hidden)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                tiles
                    .padding(.horizontal, horizontalMargin)
                    .padding(.bottom, 12)
            }
        }
    }

    private var tiles: some View {
        LazyHStack(spacing: 12) {
            ForEach(items) { item in
                tile(item).frame(width: tileWidth)
            }
        }
    }
}
