import SwiftUI
import RudolstadtCore

@MainActor final class ArtistOverviewState: KotlinStateStore<DiscoveryState> {
    private let viewModel = DiscoveryViewModel()
    var selectedGroups: [String: String] {
        get { state.groups }
        set { viewModel.selectGroups(value: newValue) }
    }
    var searchText: String {
        get { state.search }
        set { viewModel.search(value: newValue) }
    }
    var favoriteArtistsOnly: Bool {
        get { state.favoritesOnly }
        set { viewModel.favoritesOnly(value: newValue) }
    }
    init() { super.init(viewModel) }
    var hasActiveFilters: Bool { state.hasActiveFilters }
    func clearFilters() { viewModel.clearFilters() }
}
