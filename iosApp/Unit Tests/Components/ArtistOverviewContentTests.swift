#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import Rudolstadt

@MainActor
struct ArtistOverviewContentTests {
    private struct Entry: Identifiable {
        let id: Int
        let title: String
        var subtitle: String? = nil
    }

    @Test(arguments: ArtistOverviewLayout.allCases)
    func completeScreenBuildsWithoutFestivalStores(layout: ArtistOverviewLayout) {
        let entries = [Entry(id: 1, title: "Prepared artist", subtitle: "Germany")]
        let page = NavigationStack {
            ArtistCollection(
                entries: entries, layout: .constant(layout), state: .constant(ArtistOverviewState()),
                groups: [], showsDiscovery: false, onShowWorldMap: {}
            ) { item, grid in
                NavigationLink(value: item.id) { itemView(item, grid: grid) }
            } discovery: { EmptyView() }
        }
        let size = UIHostingController(rootView: page.frame(width: 390, height: 844))
            .sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(abs(size.width - 390) < 1)
        #expect(abs(size.height - 844) < 1)
    }

    @Test(arguments: ArtistOverviewLayout.allCases)
    func emptyCollectionBuildsWithoutRowsOrStores(layout: ArtistOverviewLayout) {
        let view = ArtistCollection(
            entries: [Entry](), layout: .constant(layout), state: .constant(ArtistOverviewState(favoriteArtistsOnly: true)),
            groups: [], showsNavigation: false, showsDiscovery: false, onShowWorldMap: {}
        ) { _, _ in Text("Unexpected row") } discovery: { EmptyView() }
        let size = UIHostingController(rootView: view.frame(width: 320, height: 600))
            .sizeThatFits(in: CGSize(width: 320, height: 600))
        #expect(size.width == 320)
        #expect(size.height == 600)
    }

    @Test
    func accessibilityKeepsCompactGridAtTwoColumns() {
        #expect(ArtistGridLayout.columns(for: .large, density: .compact).count == 3)
        #expect(ArtistGridLayout.columns(for: .accessibility2, density: .compact).count == 2)
    }

    @Test
    func accessibilityGridUsesAvailableWidthForTwoReadableColumns() {
        let minimum: CGFloat = 165
        let threshold = 2 * minimum + ArtistGridLayout.columnSpacing
        for density in ArtistGridDensity.allCases {
            let narrow = ArtistGridLayout.columns(for: .accessibility3, density: density,
                availableWidth: threshold - 1, minimumCaptionWidth: minimum)
            let wide = ArtistGridLayout.columns(for: .accessibility3, density: density,
                availableWidth: threshold, minimumCaptionWidth: minimum)
            #expect(narrow.count == 1)
            #expect(wide.count == 2)
        }
    }

    @Test
    func clearingFiltersKeepsTheSearchAndFavoritesScope() {
        var state = ArtistOverviewState()
        state.favoriteArtistsOnly = true
        state.searchText = "Ruut"
        state.selectedGroups = ["kind": "workshop"]
        #expect(state.hasActiveFilters)
        state.clearFilters()
        #expect(!state.hasActiveFilters)
        #expect(state.searchText == "Ruut")
        #expect(state.favoriteArtistsOnly)
    }

    @Test
    func longListTitleGrowsForLargeTextWithoutExceedingTheViewport() {
        let row = itemView(.init(id: 1, title: "La Vespa Cougourdon Ourchestra with special guests"), grid: false)
        let regular = measure(row, width: 320)
        let accessible = measure(row.dynamicTypeSize(.accessibility5), width: 320)
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 320)
    }

    @Test
    func longGridCaptionGrowsInsideANarrowColumn() {
        let short = measure(itemView(.init(id: 1, title: "Duo Ruut"), grid: true), width: 100)
        let long = measure(itemView(.init(id: 2, title: "La Vespa Cougourdon Ourchestra with special guests"), grid: true)
            .dynamicTypeSize(.accessibility2), width: 100)
        #expect(long.height > short.height)
        #expect(long.width <= 100)
    }

    @Test(arguments: ArtistOverviewLayout.allCases)
    func layoutSelectionPreservesTheExistingPreferences(layout: ArtistOverviewLayout) {
        let defaults = TestFixtures.isolatedUserDefaults()
        let settings = UserSettings(userDefaults: defaults)
        settings.artistOverviewLayout = layout
        #expect(settings.artistOverviewLayout == layout)
        #expect(UserSettings(userDefaults: defaults).artistOverviewLayout == layout)
        // Switching to the list must keep the user's preferred grid density.
        settings.artistGridDensity = .compact
        settings.artistOverviewLayout = .list
        #expect(settings.artistGridDensity == .compact)
    }

    @ViewBuilder private func itemView(_ item: Entry, grid: Bool) -> some View {
        if grid {
            ArtistOverviewGridItem(title: item.title, subtitle: item.subtitle) { Color.blue }
                rating: { CompactArtistRatingContent(rating: 3, iconName: nil, style: .imageOverlay) }
                friends: { EmptyView() }
                decorateArtwork: { $0 }
        } else {
            ArtistOverviewListItem(title: item.title) { Color.blue.frame(width: 56, height: 49) }
                friends: { EmptyView() }
                rating: { CompactArtistRatingContent(rating: 3, iconName: nil).frame(width: 21, height: 21) }
        }
    }

    private func measure<V: View>(_ view: V, width: CGFloat) -> CGSize {
        UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: CGSize(width: width, height: 3000))
    }
}
#endif
