import SwiftUI

/// Layout inputs shared by the app's adapters and the independent gallery.
struct ArtistDetailContentLayout {
    let showsInlineIdentity: Bool
    let horizontalMargin: CGFloat
    let sectionSpacing: CGFloat

    var introTopPadding: CGFloat { showsInlineIdentity ? sectionSpacing : 12 }
}

/// The complete page layout. Data access, media playback, navigation and editing stay with callers.
struct ArtistDetailContent<Hero: View, Profile: View, Primary: View, Supporting: View>: View {
    let usesEdgeToEdgeHero: Bool
    let allowsColumns: Bool
    let horizontalMargin: CGFloat
    let backgroundColor: Color
    let isTitleVisible: Bool
    let scrollRequestID: Int?
    let scrollTargetID: Int?
    let onProfileAppear: () -> Void
    @ViewBuilder let hero: () -> Hero
    @ViewBuilder let profile: () -> Profile
    @ViewBuilder let primary: (ArtistDetailContentLayout) -> Primary
    @ViewBuilder let supporting: (CGFloat) -> Supporting

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var minimumInformationWidth: CGFloat = 360

    private var sectionSpacing: CGFloat { dynamicTypeSize.isAccessibilitySize ? 24 : 20 }

    var body: some View {
        GeometryReader { geometry in
            detailLayout(availableWidth: geometry.size.width)
        }
    }

    @ViewBuilder
    private func detailLayout(availableWidth: CGFloat) -> some View {
        let canUseColumns =
            allowsColumns && !dynamicTypeSize.isAccessibilitySize
            && availableWidth >= 220 + minimumInformationWidth + 3 * horizontalMargin
        if #available(iOS 16.0, macOS 13.0, *), canUseColumns {
            ViewThatFits(in: .vertical) {
                HStack(alignment: .top, spacing: 0) {
                    profile()
                        .frame(width: min(320, max(220, availableWidth / 3)))
                        .padding(.leading, horizontalMargin)
                        .padding(.vertical, 12)
                        .onAppear(perform: onProfileAppear)
                    detailScrollView(showsProfile: false)
                        .frame(idealHeight: 0)
                }
                detailScrollView(showsProfile: true)
            }
        } else {
            detailScrollView(showsProfile: true)
        }
    }

    private func column<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: 720, alignment: .leading)
            .padding(.horizontal, horizontalMargin)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private func detailScrollView(showsProfile: Bool) -> some View {
        let showsHero = usesEdgeToEdgeHero && showsProfile && !dynamicTypeSize.isAccessibilitySize
        let layout = ArtistDetailContentLayout(
            showsInlineIdentity: showsProfile && !showsHero,
            horizontalMargin: horizontalMargin, sectionSpacing: sectionSpacing)
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if showsHero { hero() }
                    column { primary(layout) }.background(backgroundColor)
                    column { supporting(sectionSpacing) }.background(backgroundColor)
                }
            }
            .task(id: scrollRequestID) {
                guard let scrollTargetID else { return }
                await Task.yield()
                guard !Task.isCancelled else { return }
                reader.scrollTo(scrollTargetID, anchor: .center)
            }
        }
        .ignoresSafeArea(.container, edges: showsHero ? .top : [])
        .modifier(DetailTopScrollEdgeEffect(isHidden: showsHero && isTitleVisible))
    }
}

struct ArtistDetailPrimaryContent<Header: View, Intro: View, Links: View, Events: View, Video: View>: View {
    let layout: ArtistDetailContentLayout
    let hasEvents: Bool
    let hasVideo: Bool
    @ViewBuilder let header: () -> Header
    @ViewBuilder let intro: () -> Intro
    @ViewBuilder let links: () -> Links
    @ViewBuilder let events: () -> Events
    @ViewBuilder let video: () -> Video

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if layout.showsInlineIdentity { header() }
            intro()
            links()
            if hasEvents { events().padding(.top, layout.sectionSpacing) }
            if hasVideo { video().padding(.top, layout.sectionSpacing) }
        }
        .padding(.top, layout.showsInlineIdentity ? 8 : 0)
    }
}

struct ArtistDetailSupportingContent<SimilarArtists: View>: View {
    let description: String?
    let hasSimilarArtists: Bool
    let sectionSpacing: CGFloat
    @ViewBuilder let similarArtists: () -> SimilarArtists
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            ArtistDescriptionBlock(description: description)
                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 28 : 24)
            if hasSimilarArtists { similarArtists().padding(.top, sectionSpacing) }
        }
        .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 24 : 20)
    }
}
