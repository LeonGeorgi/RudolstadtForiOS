import Foundation
import SwiftUI

struct ArtistListView: View {
    let navigate: (AppNavigationRoute) -> Void

    @Environment(\.festivalData) private var festivalData
    @State private var indexCache = ArtistOverviewIndexCache()
    @Environment(\.locale) private var locale

    init(navigate: @escaping (AppNavigationRoute) -> Void = { _ in }) { self.navigate = navigate }

    var body: some View {
        ArtistBrowseView(
            index: indexCache.index(for: festivalData.artists, locale: locale), navigate: navigate
        )
        .task { ArtistWorldMapView.preloadResources() }
    }
}

#if DEBUG
struct ArtistListView_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        NavigationStack {
            ArtistListView().navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewMockEnvironment(suiteName: "ArtistListViewPreview")
    }
}
#endif
