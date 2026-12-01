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
