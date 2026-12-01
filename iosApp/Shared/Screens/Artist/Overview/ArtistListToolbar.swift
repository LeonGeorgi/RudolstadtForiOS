import SwiftUI

struct ArtistListToolbar: ToolbarContent {
    @Environment(\.festivalData) private var festivalData
    @ObservedObject var state: ArtistOverviewState
    let currentTipID: String?
    let browseGenreOptions: [BrowseTaxonomyEntry]
    let localizedBrowseGenreLabel: (String) -> String
    let showWorldMap: () -> Void

    var body: some ToolbarContent {
        ArtistOverviewToolbar(showsDiscovery: festivalData.tags.contains(where: \.isDiscoverable),
            onShowWorldMap: showWorldMap) {
            NavigationLink(value: AppNavigationRoute.programDiscovery(tagID: nil)) {
                Label("program.discovery.title", systemImage: "tag")
            }
        } presentation: {
            ArtistOverviewPresentationMenu(selection: layoutSelection)
                .appPopoverTip(DiscoverabilityTips.artistViewMode, currentTipID: currentTipID, arrowEdge: .top)
        } favorites: {
            ArtistOverviewFavoritesButton(favoritesOnly: $state.favoriteArtistsOnly)
                .appPopoverTip(DiscoverabilityTips.artistFavorites, currentTipID: currentTipID, arrowEdge: .top)
        } filters: {
            ArtistOverviewFilterMenu(groups: filterGroups, hasActiveFilters: state.hasActiveFilters,
                selectedGroups: $state.selectedGroups, onClear: state.clearFilters)
                .appPopoverTip(DiscoverabilityTips.artistFilters, currentTipID: currentTipID, arrowEdge: .top)
        }
    }

    private var filterGroups: [ArtistOverviewFilterGroup] {
        (festivalData.features.groupings.value?.groupings ?? []).map { grouping in
            .init(id: grouping.id, title: grouping.title.resolved(), options: grouping.groups.map {
                .init(id: $0.id, title: $0.title.resolved())
            })
        }
    }

    @EnvironmentObject private var settings: UserSettings
    private var layoutSelection: Binding<ArtistOverviewLayout> {
        Binding {
            settings.artistOverviewLayout
        } set: { settings.artistOverviewLayout = $0 }
    }
}

extension UserSettings {
    var artistOverviewLayout: ArtistOverviewLayout {
        get {
            artistPresentationMode == .list ? .list :
                (artistGridDensity == .comfortable ? .comfortableGrid : .compactGrid)
        }
        set {
            switch newValue {
            case .list: artistPresentationMode = .list
            case .comfortableGrid: artistGridDensity = .comfortable; artistPresentationMode = .grid
            case .compactGrid: artistGridDensity = .compact; artistPresentationMode = .grid
            }
        }
    }
}
