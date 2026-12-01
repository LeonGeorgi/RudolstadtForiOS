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

struct ArtistOverviewItemData: Identifiable {
    let id: Int
    let title: String
    var subtitle: String? = nil
}

/// Complete collection layout. Entries are already searched, filtered and ordered.
struct ArtistOverviewItemsContent<Row: View, Link: View>: View {
    let entries: [ArtistOverviewItemData]
    let layout: ArtistOverviewLayout
    let emptyMessageKey: LocalizedStringKey
    @ViewBuilder let row: (ArtistOverviewItemData, Bool) -> Row
    @ViewBuilder let link: (Int, Bool, Row) -> Link
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if layout.isGrid {
            ScrollView {
                if entries.isEmpty {
                    ArtistOverviewEmptyMessage(emptyMessageKey).frame(minHeight: 240)
                } else {
                    LazyVGrid(columns: ArtistGridLayout.columns(for: dynamicTypeSize, density: layout.density),
                              spacing: ArtistGridLayout.rowSpacing) {
                        ForEach(entries) { item in
                            link(item.id, true, row(item, true))
                                .buttonStyle(.plain).accessibilityIdentifier("artist-\(item.id)")
                        }
                    }
                    .padding(.horizontal, ArtistGridLayout.horizontalPadding)
                    .padding(.vertical, 14)
                }
            }
        } else {
            List {
                if entries.isEmpty {
                    emptyListRow
                } else {
                    ForEach(entries) { item in
                        link(item.id, false, row(item, false))
                            .accessibilityIdentifier("artist-\(item.id)")
                            .listRowInsets(.init(top: 0, leading: 0, bottom: 0, trailing: 16))
                    }
                }
            }.listStyle(.plain)
        }
    }

    @ViewBuilder private var emptyListRow: some View {
        let row = ArtistOverviewEmptyMessage(emptyMessageKey)
            .frame(maxWidth: .infinity, minHeight: 240)
            .listRowInsets(.init(top: 20, leading: 24, bottom: 20, trailing: 24))
        if #available(macOS 13.0, *) {
            row.listRowSeparator(.hidden)
        } else {
            row
        }
    }
}

struct ArtistOverviewScreenContent<Row: View, Link: View, Toolbar: ToolbarContent>: View {
    let entries: [ArtistOverviewItemData]
    let layout: ArtistOverviewLayout
    let emptyMessageKey: LocalizedStringKey
    let titleKey: LocalizedStringKey
    @Binding var searchText: String
    @ViewBuilder let row: (ArtistOverviewItemData, Bool) -> Row
    @ViewBuilder let link: (Int, Bool, Row) -> Link
    @ToolbarContentBuilder let toolbar: () -> Toolbar

    var body: some View {
        ArtistOverviewItemsContent(entries: entries, layout: layout, emptyMessageKey: emptyMessageKey,
                                   row: row, link: link)
            .searchable(text: $searchText)
            .autocorrectionDisabled(true)
            .navigationTitle(titleKey)
            .toolbar(content: toolbar)
            #if os(iOS)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(nil, for: .navigationBar)
            #endif
    }
}

struct ArtistOverviewListItem<Artwork: View, Friends: View, Rating: View>: View {
    let title: String
    var showsFriends = false
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let friends: () -> Friends
    @ViewBuilder let rating: () -> Rating

    var body: some View {
        FestivalListRow { artwork() } content: { FestivalListRowTitle(title) } accessories: {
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
    @ViewBuilder let decorateArtwork: (ArtistArtwork<Artwork, Rating, ArtistOverviewGridFriends<Friends>>) -> DecoratedArtwork

    // The transition decorates the complete artwork, including its rating and friend overlays.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            decorateArtwork(ArtistArtwork(image: artwork, rating: rating) { ArtistOverviewGridFriends(content: friends()) })
            ArtistGridCaption(title: title, subtitle: subtitle)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct ArtistOverviewGridFriends<Content: View>: View {
    let content: Content
    var body: some View { content.padding(8) }
}
