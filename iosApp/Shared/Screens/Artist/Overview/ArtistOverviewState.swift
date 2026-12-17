import SwiftUI
import RudolstadtCore

@MainActor
final class ArtistOverviewState: ObservableObject {
    private let viewModel = DiscoveryViewModel()
    private var observation: StateSubscription?
    var selectedGroups: [String: String] {
        get { viewModel.current.groups }
        set { viewModel.selectGroups(value: newValue) }
    }
    var searchText: String {
        get { viewModel.current.search }
        set { viewModel.search(value: newValue) }
    }
    var favoriteArtistsOnly: Bool {
        get { viewModel.current.favoritesOnly }
        set { viewModel.favoritesOnly(value: newValue) }
    }
    init() { observation = viewModel.observe { [weak self] _ in self?.objectWillChange.send() } }
    deinit { observation?.cancel() }
    var hasActiveFilters: Bool { viewModel.current.hasActiveFilters }
    func clearFilters() { viewModel.clearFilters() }
}
