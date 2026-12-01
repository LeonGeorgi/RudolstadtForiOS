import SwiftUI

struct ArtistDetailTheme {
    let pageBackground: Color
    let actionSurface: Color
    let contentSurface: Color
    let separator: Color
    let imageBorder: Color

    static func fallback(for colorScheme: ColorScheme) -> Self {
        let isDark = colorScheme == .dark
        #if canImport(UIKit)
        let pageBackground = Color(uiColor: .systemBackground)
        let contentSurface = Color(uiColor: .secondarySystemBackground)
        #else
        let pageBackground = Color(nsColor: .windowBackgroundColor)
        let contentSurface = Color(nsColor: .controlBackgroundColor)
        #endif
        return Self(
            pageBackground: pageBackground,
            actionSurface: Color.primary.opacity(isDark ? 0.12 : 0.08),
            contentSurface: contentSurface,
            separator: Color.primary.opacity(isDark ? 0.22 : 0.12),
            imageBorder: Color.primary.opacity(isDark ? 0.22 : 0.15)
        )
    }
}

private struct ArtistDetailThemeKey: EnvironmentKey {
    static let defaultValue = ArtistDetailTheme.fallback(for: .light)
}

extension EnvironmentValues {
    var artistDetailTheme: ArtistDetailTheme {
        get { self[ArtistDetailThemeKey.self] }
        set { self[ArtistDetailThemeKey.self] = newValue }
    }
}
