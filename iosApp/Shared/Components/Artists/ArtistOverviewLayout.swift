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
        density: ArtistGridDensity
    ) -> [GridItem] {
        let columnCount =
            dynamicTypeSize.isAccessibilitySize
            ? ArtistGridDensity.comfortable.rawValue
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

