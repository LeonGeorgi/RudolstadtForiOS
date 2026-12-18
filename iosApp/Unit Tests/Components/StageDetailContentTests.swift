#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import Rudolstadt

@MainActor
struct StageDetailContentTests {
    @Test(arguments: [false, true])
    func entirePageBuildsWithoutFestivalStores(hero: Bool) {
        let data = StageDetailScreenData(title: "Prepared stage",
            badge: .init(code: "3", color: .stageType1),
            tags: [.init(id: "area", title: "Prepared area", systemImage: "map")],
            description: "Prepared location information.")
        let page = StageDetailLayout(data: data, usesEdgeToEdgeHero: hero,
            days: [.init(id: "fr", label: "Friday")], selectedDay: .constant("fr"),
            events: [StageDetailDay(id: "1", label: "Prepared artist")],
            nearby: [StageDetailDay(id: "next", label: "Nearby stage")],
            onTitleVisibilityChange: { _ in }, onOpenMap: {}) { _ in
            StageMapPreviewSurface(state: .unavailable) { EmptyView() }
        } eventLink: { event in
            Button(action: {}) {
                StageDetailEventRow(isHighlighted: false) {
                    ConcertRow(time: "18:30", title: event.label, tag: nil) {
                        Color.blue.frame(width: 56, height: 49)
                    } accessories: { EventSavedControlLabel(isSaved: true) }
                }
            }
        } nearbyLink: { place in
            Button(action: {}) {
                StageNearbyRow(title: place.label, walkTimeAndDistance: "12 minutes · 850 metres") { badge }
            }
        }
        let size = UIHostingController(rootView: page.frame(width: 390, height: 844))
            .sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(abs(size.width - 390) < 1)
        #expect(abs(size.height - 844) < 1)
    }

    @Test
    func locationInfoCanExpandAndIsVisibleWithoutConcerts() {
        let collapsed = measure(sheetHeader(hasEvents: true, expanded: false))
        let expanded = measure(sheetHeader(hasEvents: true, expanded: true))
        let informationOnly = measure(sheetHeader(hasEvents: false, expanded: false))
        #expect(expanded.height > collapsed.height + 80)
        #expect(informationOnly.height > collapsed.height + 80)
        #expect(expanded.width <= 320)
    }

    @Test
    func nearbyRowGrowsForLargeAccessibilityText() {
        let regular = measure(nearbyRow)
        let accessible = measure(nearbyRow.dynamicTypeSize(.accessibility5))
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 320)
    }

    @Test(arguments: [false, true])
    func concertRowKeepsLongTextInsideCompactWidth(showsStage: Bool) {
        let row = ConcertRow(
            time: "18:30", title: "La Vespa Cougourdon Ourchestra with special guests",
            stage: showsStage ? "An unusually long stage name" : nil, tag: "A long prepared workshop label") {
            Color.blue.frame(width: 56, height: 49)
        } accessories: { EventSavedControlLabel(isSaved: true) }
        let regular = measure(row)
        let accessible = measure(row.dynamicTypeSize(.accessibility5))
        #expect(regular.width <= 320)
        #expect(accessible.width <= 320)
        #expect(accessible.height > regular.height)
    }

    private var badge: some View {
        StageNumberBadge(code: "3", backgroundColor: .stageType1, size: 30)
    }

    private var nearbyRow: some View {
        StageNearbyRow(title: "A nearby concert stage with a long name",
                       walkTimeAndDistance: "12 minutes · 850 metres") { badge }
    }

    private func sheetHeader(hasEvents: Bool, expanded: Bool) -> some View {
        let data = StageDetailScreenData(
            title: "Prepared stage", badge: .init(code: "3", color: .stageType1),
            description: String(repeating: "Prepared information about the stage. ", count: 12))
        return StageDetailSheetHeader(
            data: data, labels: .init(), hasEvents: hasEvents,
            onTitleVisibilityChange: { _ in }, showsLocationInfo: expanded)
    }

    private func measure<V: View>(_ view: V) -> CGSize {
        UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: CGSize(width: 320, height: 3_000))
    }
}
#endif
