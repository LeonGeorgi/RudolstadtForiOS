import SwiftUI

struct ArtistDetailConcertData: Identifiable {
    let id: Int
    let stage: String
    var weekday: String?
    var time: String?
    var timeAccessibilityLabel = Text("")
    var tag: String?
    var unknownTime: String?
    var conflicts: [String] = []
    var isHighlighted = false
    var metadataLineCount: Int { 1 + (tag == nil ? 0 : 1) + (unknownTime == nil ? 0 : 1) + conflicts.count }
}

/// Complete shared event label, including missing times, conflicts and friend badges.
struct ArtistDetailConcertLabel<Friends: View>: View {
    let data: ArtistDetailConcertData
    let timeBadgeSize: CGFloat
    @ViewBuilder let friends: () -> Friends
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.festivalAccentColor) private var accent

    var body: some View {
        FestivalListRow(hasThirdLine: data.metadataLineCount > 2) {
            if !dynamicTypeSize.isAccessibilitySize {
                TimeBadge(weekday: data.weekday, time: data.time, accentColor: accent, size: timeBadgeSize)
                    .accessibilityLabel(data.timeAccessibilityLabel)
            }
        } content: {
            if dynamicTypeSize.isAccessibilitySize {
                let parts = [data.weekday, data.time].compactMap { $0 }
                if !parts.isEmpty {
                    Text(parts.joined(separator: " · ")).font(FestivalListRowStyle.timeFont).monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let tag = data.tag {
                Text(tag).font(FestivalListRowStyle.tagFont).foregroundStyle(.secondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            }
            if let time = data.unknownTime {
                Text(time).font(FestivalListRowStyle.timeFont).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FestivalListRowTitle(data.stage, lineLimit: 1)
            ForEach(Array(data.conflicts.enumerated()), id: \.offset) { _, conflict in
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.circle").font(.caption)
                    Text(conflict).font(.caption)
                }
                .foregroundStyle(.primary.opacity(0.72))
            }
        } accessories: {
            friends()
        }
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }
}

/// Native links decorate labels supplied here; they never rebuild the row layout.
struct ArtistDetailConcertsContent<Friends: View, LabelLink: View, Saved: View, ChevronLink: View>: View {
    let events: [ArtistDetailConcertData]
    let horizontalHighlightBleed: CGFloat
    @ViewBuilder let friends: (Int) -> Friends
    @ViewBuilder let link: (Int, ArtistDetailConcertLabel<Friends>) -> LabelLink
    @ViewBuilder let savedControl: (Int) -> Saved
    @ViewBuilder let chevron: (Int, ArtistDetailConcertChevron) -> ChevronLink
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.artistDetailTheme) private var theme
    private var badgeSize: CGFloat { dynamicTypeSize.isAccessibilitySize ? 0 : 48 }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                ArtistDetailEventRow(
                    isHighlighted: event.isHighlighted, horizontalHighlightBleed: horizontalHighlightBleed,
                    highlightColor: .rudolstadt, separatorColor: theme.separator, timeBadgeSize: badgeSize,
                    showsDivider: index < events.count - 1
                ) {
                    HStack(spacing: 0) {
                        link(
                            event.id,
                            ArtistDetailConcertLabel(data: event, timeBadgeSize: badgeSize) {
                                friends(event.id)
                            }
                        )
                        .buttonStyle(.plain).frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        savedControl(event.id)
                        chevron(event.id, ArtistDetailConcertChevron()).buttonStyle(.plain)
                            .accessibilityHidden(true)
                    }
                }
                .id(event.id)
            }
        }
    }
}

struct ArtistDetailSimilarData: Identifiable {
    let id: Int
    let title: String
    var countries: String?
}

struct ArtistDetailSimilarLabel<Artwork: View, Rating: View>: View {
    let artist: ArtistDetailSimilarData
    let artwork: Artwork
    let rating: Rating

    var body: some View {
        FestivalListRow {
            artwork
        } content: {
            FestivalListRowTitle(artist.title)
            if let countries = artist.countries {
                Text(countries).font(.subheadline).foregroundStyle(.secondary)
            }
        } accessories: {
            rating
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4).contentShape(Rectangle())
    }
}

struct ArtistDetailSimilarArtistsContent<Artwork: View, Rating: View, Link: View>: View {
    let title: Text
    let artists: [ArtistDetailSimilarData]
    @ViewBuilder let artwork: (Int) -> Artwork
    @ViewBuilder let rating: (Int) -> Rating
    @ViewBuilder let link: (Int, ArtistDetailSimilarLabel<Artwork, Rating>) -> Link

    var body: some View {
        ArtistDetailSimilarSection(title: title) {
            ForEach(artists) { artist in
                link(
                    artist.id,
                    ArtistDetailSimilarLabel(
                        artist: artist, artwork: artwork(artist.id), rating: rating(artist.id))
                )
                .buttonStyle(.plain).accessibilityIdentifier("similar-artist-\(artist.id)")
            }
        }
    }
}

struct ArtistDetailVideoSection<Content: View>: View {
    let title: Text
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArtistDetailSectionLabel(title: title)
            content()
        }
    }
}

struct ArtistDetailConcertChevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
            .foregroundStyle(.secondary.opacity(0.75)).frame(width: 20, height: 44).contentShape(Rectangle())
    }
}
