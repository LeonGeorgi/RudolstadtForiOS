import SwiftUI

private struct GalleryShowsNavigationKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    /// iOS on Mac merges nested native navigation bars into the library window.
    /// Compare collections directly; Single and standalone exports retain native screen chrome.
    var galleryShowsNavigation: Bool {
        get { self[GalleryShowsNavigationKey.self] }
        set { self[GalleryShowsNavigationKey.self] = newValue }
    }
}

extension View {
    func galleryEnvironment(dark: Bool, typeSize: DynamicTypeSize, locale: String = "de_DE") -> some View {
        environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.dynamicTypeSize, typeSize)
            .environment(\.locale, Locale(identifier: locale))
    }

    @ViewBuilder func galleryNavigation<Screen: View>(
        _ enabled: Bool, @ViewBuilder configure: (Self) -> Screen
    ) -> some View {
        if enabled {
            NavigationStack { configure(self) }
        } else {
            self
        }
    }
}
