#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import Rudolstadt

@MainActor
struct ArtistDetailContentTests {
    @Test(arguments: [false, true])
    func entirePageBuildsWithoutFestivalStores(hero: Bool) {
        let data = ArtistDetailScreenData(title: "Prepared artist", summary: "Prepared summary",
            note: "A read-only note", noteAccess: .readOnly,
            countries: [.init(name: "Germany")], description: "Prepared description", hasEvents: true,
            hasVideo: true, hasSimilarArtists: true)
        let page = ArtistDetailScreenContent(data: data, usesEdgeToEdgeHero: hero, allowsColumns: !hero,
            onTitleVisibilityChange: { _ in }, onEditNote: {}) { _ in
            Color.blue.aspectRatio(1, contentMode: .fit)
        } rating: { _ in
            RatingTriggerControlLabel(rating: 2, positiveIcon: "heart.fill", alternativeIcon: nil)
        } decorateNote: { $0 }
            links: { _ in links(visible: true) }
            events: { margin in
                ArtistDetailConcertsContent(events: [.init(id: 1, stage: "Prepared stage", weekday: "Fr", time: "18:30")],
                    horizontalHighlightBleed: margin) { _ in EmptyView() }
                    link: { _, label in Button(action: {}) { label } }
                    savedControl: { _ in EventSavedControlLabel(isSaved: true) }
                    chevron: { _, label in Button(action: {}) { label } }
            } video: { Color.gray.frame(height: 100) }
            similarArtists: {
                ArtistDetailSimilarArtistsContent(title: Text("Similar artists"),
                    artists: [.init(id: 2, title: "Prepared similar artist")]) { _ in Color.blue.frame(width: 56, height: 49) }
                    rating: { _ in EmptyView() }
                    link: { _, label in Button(action: {}) { label } }
            }
        let size = UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(abs(size.width - 390) < 1)
        #expect(abs(size.height - 844) < 1)
    }

    @Test
    func missingOptionalSectionsDoNotLeaveTheirSpacingBehind() {
        let layout = ArtistDetailContentLayout(showsInlineIdentity: true, horizontalMargin: 16, sectionSpacing: 20)
        let minimal = measure(primary(layout: layout, hasEvents: false, hasVideo: false))
        let populated = measure(primary(layout: layout, hasEvents: true, hasVideo: true))
        // The 44 pt header and 50 pt summary fit below 120 pt only when absent
        // sections contribute no extra gaps. Don't assert offscreen lazy-row heights.
        #expect(minimal.height < 120)
        #expect(populated.height > minimal.height)
        #expect(populated.width <= 390)
    }

    @Test
    func accessibleIntroStacksLongSummaryAndReadOnlyNote() {
        let text = "A long prepared artist summary with enough words to wrap on a compact screen."
        let view = ArtistDetailIntroContent(summary: text, topPadding: 20) {
            ArtistNoteBlock(note: "Meet at the stage before the concert.", isReadOnly: true, onEdit: {})
        }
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
        let row = ArtistDetailConcertLabel(data: .init(id: 1, stage: "A long prepared concert stage",
            tag: "WORKSHOP", unknownTime: "Time to be announced", conflicts: ["Overlaps with another concert"]),
            timeBadgeSize: 52) { EventSavedControlLabel(isSaved: true) }
        let regular = measure(row)
        let accessible = measure(row.dynamicTypeSize(.accessibility5))
        #expect(accessible.height > regular.height)
        #expect(accessible.width <= 390)
    }

    private func primary(layout: ArtistDetailContentLayout, hasEvents: Bool, hasVideo: Bool) -> some View {
        ArtistDetailPrimaryContent(layout: layout, hasEvents: hasEvents, hasVideo: hasVideo) {
            Text("Prepared artist").frame(height: 44)
        } intro: {
            Text("Summary").frame(height: 50)
        } links: {
            EmptyView()
        } events: {
            Text("Prepared events").frame(height: 80)
        } video: {
            Color.gray.frame(height: 100)
        }
    }

    private func links(visible: Bool) -> some View {
        ArtistDetailLinksContent(hasLinks: visible, hasMusicButtons: true, showsAttribution: true,
            attribution: Text("Apple Music"), topPadding: 20) {
            AudioPreviewButton(isPlaying: false, isLoading: false, progress: 0.4,
                label: Text("Play preview"), value: Text("12 of 30 seconds"), action: {})
        } links: {
            ArtistDetailLinkButton(label: Text("Website"), icon: Image(systemName: "globe"), action: {})
        }
    }

    private func measure<V: View>(_ view: V) -> CGSize {
        UIHostingController(rootView: view.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: CGSize(width: 390, height: 3_000))
    }
}
#endif
