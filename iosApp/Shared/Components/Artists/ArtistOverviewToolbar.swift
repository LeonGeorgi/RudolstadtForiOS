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

struct ArtistOverviewPresentationMenu: View {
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

struct ArtistOverviewFavoritesButton: View {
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

struct ArtistOverviewFilterMenu: View {
    let groups: [ArtistOverviewFilterGroup]
    let hasActiveFilters: Bool
    @Binding var selectedGroups: [String: String]
    let onClear: () -> Void

    var body: some View {
        Menu {
            if hasActiveFilters {
                Button("filter.clear", action: onClear)
                Divider()
            }
            ForEach(groups) { grouping in
                Menu {
                    Button("artisttypes.all") { selectedGroups.removeValue(forKey: grouping.id) }
                    ForEach(grouping.options) { option in
                        Button {
                            selectedGroups[grouping.id] = option.id
                        } label: {
                            if selectedGroups[grouping.id] == option.id {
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
            FilterToolbarIcon(isActive: hasActiveFilters)
        }
        .accessibilityLabel(Text("filter.button"))
    }
}

/// The app may add tips to these controls or provide a native discovery link.
struct ArtistOverviewToolbar<Discovery: View, Presentation: View, Favorites: View, Filters: View>:
    ToolbarContent
{
    let showsDiscovery: Bool
    let onShowWorldMap: () -> Void
    @ViewBuilder let discovery: () -> Discovery
    @ViewBuilder let presentation: () -> Presentation
    @ViewBuilder let favorites: () -> Favorites
    @ViewBuilder let filters: () -> Filters

    private var leadingPlacement: ToolbarItemPlacement {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }
    private var trailingPlacement: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: leadingPlacement) {
            Button(action: onShowWorldMap) {
                Label("artists.view.world_map", systemImage: "globe.europe.africa")
            }
            .labelStyle(.iconOnly)
            if showsDiscovery { discovery().labelStyle(.iconOnly) }
        }
        ToolbarItem(placement: trailingPlacement) { presentation() }
        if #available(iOS 26.0, macOS 26.0, *) { ToolbarSpacer(.fixed, placement: trailingPlacement) }
        ToolbarItemGroup(placement: trailingPlacement) {
            favorites();
            filters()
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
