import SwiftUI

enum ArtistGridDensity: Int, CaseIterable {
    case comfortable = 2
    case compact = 3

    var systemImageName: String {
        switch self {
        case .comfortable:
            return "square.grid.2x2"
        case .compact:
            return "square.grid.3x3"
        }
    }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .comfortable:
            return "artists.grid.comfortable"
        case .compact:
            return "artists.grid.compact"
        }
    }
}

enum ArtistPresentationMode: Int, CaseIterable {
    case list = 0
    case grid = 1

    var systemImageName: String {
        switch self {
        case .list:
            return "list.bullet"
        case .grid:
            return "square.grid.3x3"
        }
    }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .list:
            return "list.title"
        case .grid:
            return "grid.title"
        }
    }
}

enum ArtistGridLayout {
    static let horizontalPadding: CGFloat = 16
    static let columnSpacing: CGFloat = 12
    static let rowSpacing: CGFloat = 18

    static func columns(
        for dynamicTypeSize: DynamicTypeSize,
        density: ArtistGridDensity,
        availableWidth: CGFloat = .infinity,
        minimumCaptionWidth: CGFloat = 0
    ) -> [GridItem] {
        let columnCount = dynamicTypeSize.isAccessibilitySize
            ? (availableWidth >= 2 * minimumCaptionWidth + columnSpacing ? 2 : 1)
            : density.rawValue

        return Array(
            repeating: GridItem(
                .flexible(),
                spacing: columnSpacing,
                alignment: .top
            ),
            count: columnCount
        )
    }
}

struct ArtistGrid<Content: View>: View {
    let density: ArtistGridDensity
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var minimumCaptionWidth: CGFloat = 84
    @State private var width: CGFloat = .infinity

    var body: some View {
        let columns = ArtistGridLayout.columns(for: dynamicTypeSize, density: density,
            availableWidth: width, minimumCaptionWidth: minimumCaptionWidth)
        let grid = LazyVGrid(columns: columns, spacing: ArtistGridLayout.rowSpacing, content: content)
        if #available(macOS 13.0, *), dynamicTypeSize.isAccessibilitySize {
            grid.onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
        } else {
            grid
        }
    }
}
