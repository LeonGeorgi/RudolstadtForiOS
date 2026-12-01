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
                        Button { onCountrySelected(code) } label: { tag(country.name) }.buttonStyle(.plain)
                    } else { tag(country.name) }
                }
            }
        }
    }

    private func tag(_ name: String) -> some View {
        DetailTag(title: name, systemImage: "globe.europe.africa.fill", appearance: appearance)
    }
}

/// The one page composition used by app and fixtures. Small slots bind images,
/// media controllers and native navigation without bringing their stores into the renderer.
struct ArtistDetailScreenContent<Artwork: View, Rating: View, Note: View, Links: View,
                                 Events: View, Video: View, SimilarArtists: View>: View {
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
    @ViewBuilder let decorateNote: (ArtistNoteBlock) -> Note
    @ViewBuilder let links: (CGFloat) -> Links
    @ViewBuilder let events: (CGFloat) -> Events
    @ViewBuilder let video: () -> Video
    @ViewBuilder let similarArtists: () -> SimilarArtists
    @Environment(\.artistDetailTheme) private var theme

    var body: some View {
        ArtistDetailContent(usesEdgeToEdgeHero: usesEdgeToEdgeHero, allowsColumns: allowsColumns,
            horizontalMargin: horizontalMargin, backgroundColor: theme.pageBackground,
            isTitleVisible: isTitleVisible, scrollRequestID: scrollRequestID, scrollTargetID: scrollTargetID,
            onProfileAppear: { onTitleVisibilityChange(true) }) {
            ArtistDetailHero(title: data.title, onTitleVisibilityChange: onTitleVisibilityChange) {
                artwork(.edgeToEdgeParallax)
            } tags: { tags(.overImage) } rating: { rating(false) }
        } profile: {
            ArtistDetailProfileContent(title: data.title) { artwork(.column) }
                tags: { tags(.inline) } rating: { rating(true) }
                .accessibilityIdentifier(data.profileAccessibilityIdentifier)
        } primary: { layout in
            ArtistDetailPrimaryContent(layout: layout, hasEvents: data.hasEvents, hasVideo: data.hasVideo) {
                ArtistDetailInlineHeader(title: data.title, onTitleVisibilityChange: onTitleVisibilityChange) {
                    artwork(.inset)
                } tags: { tags(.inline) } rating: { rating(false) }
            } intro: {
                ArtistDetailIntroContent(summary: data.summary, topPadding: layout.introTopPadding) { note }
                    .disabled(!data.isMetadataAvailable)
            } links: { links(layout.sectionSpacing) }
                events: { events(layout.horizontalMargin) }
                video: { video() }
        } supporting: { spacing in
            ArtistDetailSupportingContent(description: data.description, hasSimilarArtists: data.hasSimilarArtists,
                sectionSpacing: spacing, similarArtists: similarArtists)
        }
        .background(theme.pageBackground)
    }

    private func tags(_ appearance: DetailTag.Appearance) -> some View {
        ArtistDetailCountryTags(countries: data.countries, appearance: appearance, onCountrySelected: onCountrySelected)
    }

    @ViewBuilder private var note: some View {
        if data.noteAccess == .editable {
            decorateNote(ArtistNoteBlock(note: data.note, onEdit: onEditNote))
        } else if let note = data.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ArtistNoteBlock(note: note, isReadOnly: true, onEdit: {})
        }
    }
}
