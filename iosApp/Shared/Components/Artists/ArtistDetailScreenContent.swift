import SwiftUI

struct ArtistDetailCountry: Identifiable {
    let name: String
    var code: String? = nil
    var id: String { name }
}

enum ArtistDetailNoteAccess { case editable, readOnly }

struct ArtistDetailScreenData {
    let title: String
    var summary: String?
    var note: String?
    var noteAccess: ArtistDetailNoteAccess = .editable
    var isMetadataAvailable = true
    var countries: [ArtistDetailCountry] = []
    var description: String?
    var hasEvents = false
    var hasVideo = false
    var hasSimilarArtists = false
    var profileAccessibilityIdentifier = "artist-profile"
}

struct ArtistDetailCountryTags: View {
    let countries: [ArtistDetailCountry]
    let appearance: DetailTag.Appearance
    var onCountrySelected: ((String) -> Void)? = nil

    var body: some View {
        if !countries.isEmpty {
            DetailTags {
                ForEach(countries) { country in
                    if let code = country.code, let onCountrySelected {
                        Button {
                            onCountrySelected(code)
                        } label: {
                            tag(country.name, showsDisclosure: true).frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        tag(country.name)
                    }
                }
            }
        }
    }

    private func tag(_ name: String, showsDisclosure: Bool = false) -> some View {
        DetailTag(
            title: name, systemImage: "globe.europe.africa.fill", appearance: appearance,
            showsDisclosure: showsDisclosure)
    }
}

/// The one page composition used by app and fixtures. Small slots bind images,
/// media controllers and native navigation without bringing their stores into the renderer.
struct ArtistDetailScreenContent<
    Artwork: View, Rating: View, Links: View, Events: View, Video: View, SimilarArtists: View
>: View {
    let data: ArtistDetailScreenData
    var usesEdgeToEdgeHero = false
    var allowsColumns = false
    var horizontalMargin: CGFloat = 16
    var isTitleVisible = true
    var scrollRequestID: Int? = nil
    var scrollTargetID: Int? = nil
    let onTitleVisibilityChange: (Bool) -> Void
    var onCountrySelected: ((String) -> Void)? = nil
    let onEditNote: () -> Void
    @ViewBuilder let artwork: (ArtistDetailImagePresentation) -> Artwork
    @ViewBuilder let rating: (Bool) -> Rating
    @ViewBuilder let links: (CGFloat) -> Links
    @ViewBuilder let events: (CGFloat) -> Events
    @ViewBuilder let video: () -> Video
    @ViewBuilder let similarArtists: () -> SimilarArtists
    @Environment(\.artistDetailTheme) private var theme

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var minimumInformationWidth: CGFloat = 360
    private var sectionSpacing: CGFloat { dynamicTypeSize.isAccessibilitySize ? 24 : 20 }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            if #available(iOS 16.0, macOS 13.0, *), allowsColumns, !dynamicTypeSize.isAccessibilitySize,
                width >= 220 + minimumInformationWidth + 3 * horizontalMargin
            {
                ViewThatFits(in: .vertical) {
                    HStack(alignment: .top, spacing: 0) {
                        ArtistDetailProfileContent(title: data.title) {
                            artwork(.column)
                        } tags: {
                            tags(.inline)
                        } rating: {
                            rating(true)
                        }
                        .accessibilityIdentifier(data.profileAccessibilityIdentifier)
                        .frame(width: min(320, max(220, width / 3))).padding(.leading, horizontalMargin)
                        .padding(.vertical, 12).onAppear { onTitleVisibilityChange(true) }
                        detailScrollView(showsProfile: false).frame(idealHeight: 0)
                    }
                    detailScrollView(showsProfile: true)
                }
            } else {
                detailScrollView(showsProfile: true)
            }
        }
        .background(theme.pageBackground)
    }

    private func column<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().frame(maxWidth: 720, alignment: .leading).padding(.horizontal, horizontalMargin)
            .frame(maxWidth: .infinity, alignment: .center).background(theme.pageBackground)
    }

    private func detailScrollView(showsProfile: Bool) -> some View {
        let showsHero = usesEdgeToEdgeHero && showsProfile && !dynamicTypeSize.isAccessibilitySize
        let showsInlineIdentity = showsProfile && !showsHero
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if showsHero {
                        ArtistDetailHero(title: data.title, onTitleVisibilityChange: onTitleVisibilityChange)
                        {
                            artwork(.edgeToEdgeParallax)
                        } tags: {
                            tags(.overImage)
                        } rating: {
                            rating(false)
                        }
                    }
                    column {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            if showsInlineIdentity {
                                ArtistDetailInlineHeader(
                                    title: data.title, onTitleVisibilityChange: onTitleVisibilityChange
                                ) {
                                    artwork(.inset)
                                } tags: {
                                    tags(.inline)
                                } rating: {
                                    rating(false)
                                }
                            }
                            ArtistDetailIntroContent(
                                summary: data.summary, topPadding: showsInlineIdentity ? sectionSpacing : 12
                            ) { note }
                            .disabled(!data.isMetadataAvailable)
                            links(sectionSpacing)
                            if data.hasEvents { events(horizontalMargin).padding(.top, sectionSpacing) }
                            if data.hasVideo { video().padding(.top, sectionSpacing) }
                        }
                        .padding(.top, showsInlineIdentity ? 8 : 0)
                    }
                    column {
                        VStack(spacing: 0) {
                            ArtistDescriptionBlock(description: data.description)
                                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 28 : 24)
                            if data.hasSimilarArtists { similarArtists().padding(.top, sectionSpacing) }
                        }
                        .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 24 : 20)
                    }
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

    private func tags(_ appearance: DetailTag.Appearance) -> some View {
        ArtistDetailCountryTags(
            countries: data.countries, appearance: appearance, onCountrySelected: onCountrySelected)
    }

    @ViewBuilder private var note: some View {
        if data.noteAccess == .editable {
            ArtistNoteBlock(
                note: data.note,
                showsAddLabel: data.summary?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true,
                onEdit: onEditNote)
        } else if let note = data.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ArtistNoteBlock(note: note, isReadOnly: true, onEdit: {})
        }
    }
}
