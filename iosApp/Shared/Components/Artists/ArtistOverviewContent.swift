import SwiftUI

enum ArtistOverviewLayout: CaseIterable, Hashable {
    case list, comfortableGrid, compactGrid

    var isGrid: Bool { self != .list }
    var density: ArtistGridDensity { self == .compactGrid ? .compact : .comfortable }
    var title: LocalizedStringKey {
        switch self {
        case .list: return "list.title"
        case .comfortableGrid: return "artists.grid.comfortable"
        case .compactGrid: return "artists.grid.compact"
        }
    }
    var systemImageName: String {
        switch self {
        case .list: return "list.bullet"
        case .comfortableGrid: return "square.grid.2x2"
        case .compactGrid: return "square.grid.3x3"
        }
    }
}

struct ArtistOverviewState {
    var searchText = ""
    var favoriteArtistsOnly = false
    var selectedGroups: [String: String] = [:]

    var hasActiveFilters: Bool { !selectedGroups.isEmpty }
    mutating func clearFilters() { selectedGroups.removeAll() }
}

/// Complete collection layout. Entries are already searched, filtered and ordered.
struct ArtistOverviewItemsContent<Entry: Identifiable, Row: View>: View {
    let entries: [Entry]
    let layout: ArtistOverviewLayout
    @Binding var state: ArtistOverviewState
    @ViewBuilder let row: (Entry, Bool) -> Row

    var body: some View {
        if layout.isGrid {
            ScrollView {
                if entries.isEmpty {
                    emptyMessage.frame(minHeight: 240)
                } else {
                    ArtistGrid(density: layout.density) {
                        ForEach(entries) { item in
                            row(item, true).buttonStyle(.plain)
                                .accessibilityIdentifier("artist-\(item.id)")
                        }
                    }
                    .padding(.horizontal, ArtistGridLayout.horizontalPadding).padding(.vertical, 14)
                }
            }
        } else {
            List {
                if entries.isEmpty {
                    emptyListRow
                } else {
                    ForEach(entries) { item in
                        row(item, false).accessibilityIdentifier("artist-\(item.id)")
                            .listRowInsets(.init(top: 0, leading: 0, bottom: 0, trailing: 16))
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    private var emptyMessage: some View {
        ArtistOverviewEmptyMessage(
            state.favoriteArtistsOnly ? "artists.saved.empty" : "artists.none-found",
            searchTerm: state.searchText, clearFilters: state.hasActiveFilters ? { state.clearFilters() } : nil)
    }

    @ViewBuilder private var emptyListRow: some View {
        let row = emptyMessage.frame(maxWidth: .infinity, minHeight: 240)
            .listRowInsets(.init(top: 20, leading: 24, bottom: 20, trailing: 24))
        if #available(macOS 13.0, *) { row.listRowSeparator(.hidden) } else { row }
    }
}

struct ArtistOverviewScreenContent<Entry: Identifiable, Row: View, Discovery: View>: View {
    let entries: [Entry]
    @Binding var layout: ArtistOverviewLayout
    @Binding var state: ArtistOverviewState
    let groups: [ArtistOverviewFilterGroup]
    let showsDiscovery: Bool
    let onShowWorldMap: () -> Void
    @ViewBuilder let row: (Entry, Bool) -> Row
    @ViewBuilder let discovery: () -> Discovery

    var body: some View {
        let title: LocalizedStringKey = state.favoriteArtistsOnly ? "rated_artists.title" : "artists.title"
        let content = ArtistOverviewItemsContent(entries: entries, layout: layout, state: $state, row: row)
            .searchable(text: $state.searchText).autocorrectionDisabled(true)
            .navigationTitle(title)
            #if os(iOS)
            .toolbarBackground(.visible, for: .navigationBar).toolbarColorScheme(nil, for: .navigationBar)
            #endif
        if #available(iOS 26.0, macOS 26.0, *) {
            content.toolbar {
                overviewToolbar
                ToolbarSpacer(.fixed, placement: trailingPlacement)
                filterControls
            }
        } else {
            content.toolbar {
                overviewToolbar
                filterControls
            }
        }
    }
}

struct ArtistOverviewListItem<Artwork: View, Friends: View, Rating: View>: View {
    let title: String
    var showsFriends = false
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let friends: () -> Friends
    @ViewBuilder let rating: () -> Rating

    var body: some View {
        FestivalListRow {
            artwork()
        } content: {
            FestivalListRowTitle(title)
        } accessories: {
            if showsFriends { friends().frame(minHeight: 24, alignment: .center) }
            rating()
        }
    }
}

struct ArtistOverviewGridItem<Artwork: View, Rating: View, Friends: View, DecoratedArtwork: View>: View {
    let title: String
    let subtitle: String?
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let rating: () -> Rating
    @ViewBuilder let friends: () -> Friends
    @ViewBuilder let decorateArtwork:
        (ArtistArtwork<Artwork, Rating, ArtistOverviewGridFriends<Friends>>) -> DecoratedArtwork

    // The transition decorates the complete artwork, including its rating and friend overlays.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            decorateArtwork(
                ArtistArtwork(image: artwork, rating: rating) {
                    ArtistOverviewGridFriends(content: friends())
                })
            ArtistGridCaption(title: title, subtitle: subtitle)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct ArtistOverviewGridFriends<Content: View>: View {
    let content: Content
    var body: some View { content.padding(8) }
}
