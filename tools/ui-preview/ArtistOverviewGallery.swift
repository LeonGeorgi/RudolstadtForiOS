import SwiftUI

/// Local examples only. Production search/order/filter rules remain in DiscoveryViewModel and ArtistOverviewIndex.
@MainActor
enum ArtistOverviewGallery {
    struct Fixture {
        var layout: ArtistOverviewLayout = .list
        var query = ""
        var favorites = false
        var groups: [String: String] = [:]
        var empty = false
        var longNames = false
        var missingImages = false
    }

    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let variants: [(String, String, CGFloat, CGFloat)] = [
            ("list", "List · ratings and friends", 390, 844),
            ("grid", "Grid · two columns", 390, 844),
            ("compact-grid", "Grid · three columns", 390, 844),
            ("search", "Search · matching artists", 390, 844),
            ("search-empty", "Search · no results", 390, 844),
            ("favorites", "Favorites · positive ratings", 390, 844),
            ("favorites-empty", "Favorites · empty profile", 390, 844),
            ("filtered", "Filters · active grouping", 390, 844),
            ("filters-empty", "Filters · no matches", 390, 844),
            ("long-names", "Narrow grid · long names", 320, 900),
            ("missing-images", "Grid · missing and loading images", 390, 844),
            ("accessibility-list", "Accessibility · list", 390, 1000),
            ("accessibility-grid", "Accessibility · compact grid becomes two columns", 390, 1000),
            ("wide-grid", "Wide · three columns", 820, 1000),
        ]
        return variants.map { name, title, width, height in
            var fixture = Fixture()
            switch name {
            case "grid": fixture.layout = .comfortableGrid
            case "compact-grid", "wide-grid", "accessibility-grid": fixture.layout = .compactGrid
            case "search": fixture.query = "Marla"
            case "search-empty": fixture.query = "No matching artist"
            case "favorites": fixture.favorites = true
            case "favorites-empty": fixture.favorites = true; fixture.empty = true
            case "filtered": fixture.groups = ["kind": "dance"]
            case "filters-empty": fixture.groups = ["kind": "workshop"]
            case "long-names": fixture.longNames = true; fixture.layout = .comfortableGrid
            case "missing-images": fixture.missingImages = true; fixture.layout = .comfortableGrid
            default: break
            }
            let content = ArtistOverviewGalleryScreen(fixture: fixture)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, name.hasPrefix("accessibility") ? .accessibility2 : .large)
                .environment(\.locale, Locale(identifier: "en"))
            return ComponentGalleryPage(name: "artist-overview-\(name)-\(mode)",
                title: "Artist overview · \(title) · \(mode)", size: CGSize(width: width, height: height),
                content: AnyView(content), usesHostingView: true)
        }
    }
}

@MainActor
private struct ArtistOverviewGalleryScreen: View {
    struct Example: Identifiable {
        let id: Int
        let title: String
        let country: String
        let rating: Int
        let friends: Int
        let kind: String
    }
    let fixture: ArtistOverviewGallery.Fixture
    @State private var layout: ArtistOverviewLayout
    @State private var query: String
    @State private var favorites: Bool
    @State private var selectedGroups: [String: String]
    @Environment(\.colorScheme) private var scheme
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    init(fixture: ArtistOverviewGallery.Fixture) {
        self.fixture = fixture
        _layout = State(initialValue: fixture.layout)
        _query = State(initialValue: fixture.query)
        _favorites = State(initialValue: fixture.favorites)
        _selectedGroups = State(initialValue: fixture.groups)
    }

    private var examples: [Example] {
        guard !fixture.empty else { return [] }
        let names = ["Antti Paalanen", "Duo Ruut", "La Vespa Cougourdon Ourchestra", "Makatumbe", "Marla Moya", "Nifty’s", "Tanzhausgeiger", "Winkeltanz"]
        return names.enumerated().map { index, title in
            Example(id: index, title: fixture.longNames ? title + " with special guests from around the world" : title,
                country: ["Finland", "Estonia", "France", "Germany"][index % 4],
                rating: [3, 0, -1, 2, 1, 0, 0, 3][index], friends: [2, 0, 1, 3, 0, 1, 0, 2][index],
                kind: index > 5 ? "dance" : "stage")
        }
    }
    private var matches: [Example] {
        examples.filter {
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)) && (!favorites || $0.rating > 0) &&
            (selectedGroups["kind"] == nil || selectedGroups["kind"] == $0.kind)
        }
    }
    private var emptyKey: LocalizedStringKey {
        favorites && query.isEmpty && selectedGroups.isEmpty ? "artists.saved.empty" : "artists.none-found"
    }
    private let groups: [ArtistOverviewFilterGroup] = [
        .init(id: "kind", title: "Artist types", options: [
            .init(id: "stage", title: "Stage"), .init(id: "dance", title: "Dance"), .init(id: "workshop", title: "Workshop")])]

    var body: some View {
        let byID = Dictionary(uniqueKeysWithValues: examples.map { ($0.id, $0) })
        Group {
            if showsNavigation {
                NavigationStack { screen(byID: byID) }
            } else {
                ArtistOverviewItemsContent(entries: matches.map { .init(id: $0.id, title: $0.title, subtitle: $0.country) },
                    layout: layout, emptyMessageKey: emptyKey) { item, grid in
                    if let example = byID[item.id] { row(example, grid: grid) }
                } link: { id, _, label in
                    NavigationLink(value: id) { label }.allowsHitTesting(false)
                }
            }
        }.tint(Color.rudolstadt)
    }

    private func screen(byID: [Int: Example]) -> some View {
            ArtistOverviewScreenContent(entries: matches.map { .init(id: $0.id, title: $0.title, subtitle: $0.country) },
                layout: layout, emptyMessageKey: emptyKey,
                titleKey: favorites ? "rated_artists.title" : "artists.title", searchText: $query) { item, grid in
                if let example = byID[item.id] { row(example, grid: grid) }
            } link: { id, _, label in NavigationLink(value: id) { label } }
                toolbar: {
                    ArtistOverviewToolbar(showsDiscovery: true, onShowWorldMap: {}) {
                        Button(action: {}) { Label("program.discovery.title", systemImage: "tag") }
                    } presentation: { ArtistOverviewPresentationMenu(selection: $layout) }
                        favorites: { ArtistOverviewFavoritesButton(favoritesOnly: $favorites) }
                        filters: {
                            ArtistOverviewFilterMenu(groups: groups, hasActiveFilters: !selectedGroups.isEmpty,
                                selectedGroups: $selectedGroups, onClear: { selectedGroups = [:] })
                        }
                }
                .navigationDestination(for: Int.self) { id in
                    Text("Local navigation example").foregroundStyle(.secondary)
                        .navigationTitle(byID[id]?.title ?? "Artist")
                }
    }

    @ViewBuilder private func row(_ entry: Example, grid: Bool) -> some View {
        if grid {
            ArtistOverviewGridItem(title: entry.title, subtitle: entry.country) {
                artwork(entry, full: true)
            } rating: {
                if entry.rating != 0 {
                    CompactArtistRatingContent(rating: entry.rating, iconName: nil, style: .imageOverlay,
                        negativeColor: .white, negativeShadowColor: .black.opacity(0.5), negativeShadowRadius: 7, negativeShadowY: 3)
                } else { Color.clear }
            } friends: { friends(entry, grid: true) }
                decorateArtwork: { $0 }
        } else {
            ArtistOverviewListItem(title: entry.title, showsFriends: entry.friends > 0) {
                artwork(entry, full: false).frame(width: 56, height: 49).clipShape(RoundedRectangle(cornerRadius: 8))
            } friends: { friends(entry, grid: false) }
                rating: {
                    if entry.rating != 0 {
                        CompactArtistRatingContent(rating: entry.rating, iconName: nil).frame(width: 21, height: 21)
                    } else if entry.friends > 0 { Color.clear.frame(width: 21, height: 21).accessibilityHidden(true) }
                }
        }
    }

    @ViewBuilder private func artwork(_ entry: Example, full: Bool) -> some View {
        if fixture.missingImages && entry.id.isMultiple(of: 2) {
            RemoteImageLoadingSkeleton(loadingStyle: .quiet)
        } else { ArtistPlaceholderImage(fullImage: full) }
    }

    @ViewBuilder private func friends(_ entry: Example, grid: Bool) -> some View {
        if entry.friends > 0 {
            ProfileRatingGroup(entries: (0..<entry.friends).map { index in
                ProfileActivityEntry(id: String(index),
                    badge: .init(displayName: ["Maya", "Sam", "Tom"][index], initials: ["MA", "SA", "TM"][index],
                                 fillColor: [.pink, .teal, .indigo][index]),
                    activity: .rating(value: 2, iconName: "heart.fill"))
            }, remainingCount: 0, style: grid ? .capsule : .plainInline,
                backgroundColor: scheme == .dark ? .black : .white,
                detailBackgroundColor: scheme == .dark ? .gray : .white)
        }
    }
}
