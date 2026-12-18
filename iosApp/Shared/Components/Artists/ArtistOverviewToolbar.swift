import SwiftUI

struct ArtistOverviewFilterGroup: Identifiable {
    let id: String
    let title: String
    let options: [Option]
    struct Option: Identifiable {
        let id: String;
        let title: String
    }
}

private struct ArtistOverviewPresentationMenu: View {
    @Binding var selection: ArtistOverviewLayout
    var body: some View {
        Menu {
            Picker("artists.view.layout", selection: $selection) {
                ForEach(ArtistOverviewLayout.allCases, id: \.self) { option in
                    Label(option.title, systemImage: option.systemImageName).tag(option)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Image(systemName: selection.systemImageName)
        }
        .accessibilityLabel(Text("artists.view.layout"))
    }
}

private struct ArtistOverviewFavoritesButton: View {
    @Binding var favoritesOnly: Bool
    @Environment(\.festivalAccentColor) private var accent
    var body: some View {
        Button {
            favoritesOnly.toggle()
        } label: {
            Image(systemName: favoritesOnly ? "heart.fill" : "heart")
        }
        .foregroundStyle(favoritesOnly ? accent : Color.primary)
        .accessibilityLabel(favoritesOnly ? Text("artists.all.button") : Text("artists.favorites.button"))
    }
}

private struct ArtistOverviewFilterMenu: View {
    let groups: [ArtistOverviewFilterGroup]
    @Binding var state: ArtistOverviewState

    var body: some View {
        Menu {
            if state.hasActiveFilters {
                Button("filter.clear") { state.clearFilters() }
                Divider()
            }
            ForEach(groups) { grouping in
                Menu {
                    Button("artisttypes.all") { state.selectedGroups.removeValue(forKey: grouping.id) }
                    ForEach(grouping.options) { option in
                        Button {
                            state.selectedGroups[grouping.id] = option.id
                        } label: {
                            if state.selectedGroups[grouping.id] == option.id {
                                Label(option.title, systemImage: "checkmark")
                            } else {
                                Text(option.title)
                            }
                        }
                    }
                } label: {
                    Text(grouping.title)
                }
            }
        } label: {
            FilterToolbarIcon(isActive: state.hasActiveFilters)
        }
        .accessibilityLabel(Text("filter.button"))
    }
}

extension ArtistOverviewScreenContent {
    private var leadingPlacement: ToolbarItemPlacement {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }
    var trailingPlacement: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    @ToolbarContentBuilder var overviewToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: leadingPlacement) {
            Button(action: onShowWorldMap) {
                Label("artists.view.world_map", systemImage: "globe.europe.africa")
            }
            .labelStyle(.iconOnly)
            if showsDiscovery { discovery().labelStyle(.iconOnly) }
        }
        ToolbarItem(placement: trailingPlacement) { ArtistOverviewPresentationMenu(selection: $layout) }
    }

    var filterControls: some ToolbarContent {
        ToolbarItemGroup(placement: trailingPlacement) {
            ArtistOverviewFavoritesButton(favoritesOnly: $state.favoriteArtistsOnly)
            ArtistOverviewFilterMenu(groups: groups, state: $state)
        }
    }
}

struct FilterToolbarIcon: View {
    @Environment(\.festivalAccentColor) private var festivalAccentColor
    let isActive: Bool

    var body: some View {
        if isActive {
            ZStack {
                Circle().fill(festivalAccentColor).frame(width: 26, height: 26)
                Image(systemName: "line.3.horizontal.decrease").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
        } else {
            Image(systemName: "line.3.horizontal.decrease.circle").foregroundStyle(.primary)
        }
    }
}
