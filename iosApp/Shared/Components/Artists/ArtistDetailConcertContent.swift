import SwiftUI

struct ArtistDetailConcertData {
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

struct ArtistDetailConcertRow<Friends: View, LabelLink: View, Saved: View, ChevronLink: View>: View {
    let data: ArtistDetailConcertData
    let horizontalHighlightBleed: CGFloat
    let showsDivider: Bool
    @ViewBuilder let friends: () -> Friends
    @ViewBuilder let link: (ArtistDetailConcertLabel<Friends>) -> LabelLink
    @ViewBuilder let savedControl: () -> Saved
    @ViewBuilder let chevron: (ArtistDetailConcertChevron) -> ChevronLink
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.artistDetailTheme) private var theme
    private var badgeSize: CGFloat { dynamicTypeSize.isAccessibilitySize ? 0 : 48 }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                link(ArtistDetailConcertLabel(data: data, timeBadgeSize: badgeSize, friends: friends))
                    .buttonStyle(.plain).frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                savedControl()
                chevron(ArtistDetailConcertChevron()).buttonStyle(.plain).accessibilityHidden(true)
            }
            .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 10 : 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if data.isHighlighted {
                    Color.rudolstadt.opacity(0.10).padding(.horizontal, -horizontalHighlightBleed)
                }
            }
            .accessibilityAddTraits(data.isHighlighted ? .isSelected : [])

            if showsDivider {
                Divider().overlay(theme.separator)
                    .padding(.leading, badgeSize > 0 ? badgeSize + FestivalListRowStyle.columnSpacing : 0)
            }
        }
    }
}

struct ArtistDetailSimilarLabel<Artwork: View, Rating: View>: View {
    let title: String
    var countries: String?
    let artwork: Artwork
    let rating: Rating

    var body: some View {
        FestivalListRow {
            artwork
        } content: {
            FestivalListRowTitle(title)
            if let countries {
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

struct ArtistDetailSimilarSection<Rows: View>: View {
    let title: Text
    @ViewBuilder let rows: () -> Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title.font(.title2.bold()).accessibilityHeading(.h2)
            rows().buttonStyle(.plain)
        }
    }
}

struct ArtistDetailVideoSection<Content: View>: View {
    let title: Text
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            title.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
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
