#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import Rudolstadt

@MainActor
struct ArtistDetailContentTests {
    @Test(arguments: [false, true])
    func entirePageBuildsWithoutFestivalStores(hero: Bool) {
        let page = ArtistDetailScreenContent(
            title: "Prepared artist", summary: "Prepared summary", note: "A read-only note",
            countries: [.init(name: "Germany")], description: "Prepared description",
            usesEdgeToEdgeHero: hero, allowsColumns: !hero, onTitleVisibilityChange: { _ in }
        ) { _ in
            Color.blue.aspectRatio(1, contentMode: .fit)
        } rating: { _ in
            RatingTriggerControlLabel(rating: 2, positiveIcon: "heart.fill", alternativeIcon: nil)
        } program: { spacing in
            links(visible: true)
            ArtistDetailConcertRow(
                data: .init(stage: "Prepared stage", weekday: "Fr", time: "18:30"),
                horizontalHighlightBleed: 16, showsDivider: false
            ) { EmptyView() }
                link: { label in Button(action: {}) { label } }
                savedControl: { EventSavedControlLabel(isSaved: true) }
                chevron: { label in Button(action: {}) { label } }
                .padding(.top, spacing)
            Color.gray.frame(height: 100).padding(.top, spacing)
        } related: { spacing in
            ArtistDetailSimilarSection(title: Text("Similar artists")) {
                Button(action: {}) {
                    ArtistDetailSimilarLabel(title: "Prepared similar artist",
                        artwork: Color.blue.frame(width: 56, height: 49), rating: EmptyView())
                }
            }
            .padding(.top, spacing)
        }
        let size = UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(abs(size.width - 390) < 1)
        #expect(abs(size.height - 844) < 1)
    }

    @Test
    func accessibleIntroStacksLongSummaryAndReadOnlyNote() {
        let text = "A long prepared artist summary with enough words to wrap on a compact screen."
        let view = ArtistDetailIntroContent(
            summary: text, note: "Meet at the stage before the concert.", topPadding: 20)
        let regular = measure(view)
        let accessible = measure(view.dynamicTypeSize(.accessibility5))
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 390)
    }

    @Test
    func hiddenLinksDoNotAllocateAnActionArea() {
        let hidden = measure(links(visible: false))
        let visible = measure(links(visible: true))
        #expect(hidden.height < 1)
        #expect(visible.height >= 50)
        #expect(visible.width <= 390)
    }

    @Test
    func longInlineIdentityGrowsWithAccessibilityText() {
        let view = ArtistDetailInlineHeader(
            title: "A very long artist name with special guests", onTitleVisibilityChange: { _ in }) {
            Color.blue.aspectRatio(8.0 / 7.0, contentMode: .fit)
        } tags: {
            DetailTags { DetailTag(title: "Deutschland", systemImage: "globe", appearance: .inline) }
        } rating: {
            RatingTriggerControlLabel(rating: 3, positiveIcon: "heart.fill", alternativeIcon: nil)
        }
        let regular = measure(view)
        let accessible = measure(view.dynamicTypeSize(.accessibility5))
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 390)
    }

    @Test
    func concertWithMissingTimeAndConflictsSupportsAccessibility() {
        let row = ArtistDetailConcertLabel(data: .init(stage: "A long prepared concert stage",
            tag: "WORKSHOP", unknownTime: "Time to be announced", conflicts: ["Overlaps with another concert"]),
            timeBadgeSize: 52) { EventSavedControlLabel(isSaved: true) }
        let regular = measure(row)
        let accessible = measure(row.dynamicTypeSize(.accessibility5))
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 390)
    }

    @Test
    func conflictLinkOpensTheArtistWithTheMatchingPerformanceSelected() {
        let concert = TestFixtures.event(id: 317, dayInJuly: 3, timeAsString: "19:00",
            stage: TestFixtures.stage(id: 3), artist: TestFixtures.artist(id: 22))
        #expect(AppNavigationRoute.artist(for: concert) == .artist(id: 22, highlightedEventId: 317))
    }

    @Test
    func emptyReadOnlyNoteHasNoAddControl() {
        #expect(measure(ArtistNoteBlock(note: "  ", showsAddLabel: true)).height < 1)
        #expect(measure(ArtistNoteBlock(note: "Existing note")).height >= 52)
    }

    @Test
    func addNoteLabelOnlyExpandsAnEmptyNote() {
        let compact = measure(ArtistNoteBlock(note: nil, onEdit: {}))
        let labeled = measure(ArtistNoteBlock(note: "  ", showsAddLabel: true, onEdit: {}))
        let note = measure(ArtistNoteBlock(note: "Meet at the stage", showsAddLabel: true, onEdit: {}))
        #expect(labeled.width > compact.width)
        #expect(labeled.height >= 44)
        #expect(note.width == 150)
    }

    @Test
    func largeRatingsAllowLabelsToWrapEvenInLandscape() {
        let palette = RatingPaletteContent(
            rating: -1, selectedIcon: "zzz", positiveIcon: "heart.fill", accentColor: .red,
            title: "Rating", resetLabel: "Reset", markersTitle: "Alternatives",
            alternativeOptions: [RatingMarkerOption(iconName: "zzz",
                label: String(repeating: "A long localized option ", count: 6))],
            positiveLabel: { String($0) }, currentValueLabel: "Other", compact: true,
            reset: {}, setRating: { _ in }, setMarker: { _ in })
        let compact = measure(palette)
        let expanded = measure(palette.dynamicTypeSize(.accessibility3))
        #expect(expanded.height > compact.height)
        #expect(abs(expanded.width - 390) < 1)
    }

    private func links(visible: Bool) -> some View {
        ArtistDetailLinksPanel(hasLinks: visible, showsPreview: true, appleMusic: nil,
            links: [.init(id: "website", label: Text("Website"), icon: Image(systemName: "globe"))],
            attribution: Text("Apple Music"), topPadding: 20) {
            AudioPreviewButton(isPlaying: false, isLoading: false, progress: 0.4,
                label: Text("Play preview"), value: Text("12 of 30 seconds"), action: {})
        } onOpenLink: { _ in }
    }

    private func measure<V: View>(_ view: V) -> CGSize {
        UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: CGSize(width: 390, height: 3_000))
    }
}
#endif
