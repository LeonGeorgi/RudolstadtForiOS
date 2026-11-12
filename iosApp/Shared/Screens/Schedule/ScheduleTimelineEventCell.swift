import Foundation
import RudolstadtCore
import SwiftUI

/// Geometry follows the pinch; text visibility changes only at discrete fit thresholds.
struct ScheduleTimelineEventCellLayout {
    enum TitleMode: Hashable {
        case hidden
        case inline
        case stacked
    }

    let ratingFrame: CGRect
    let friendFrame: CGRect
    let titleFrame: CGRect
    let titleMode: TitleMode
    let titleFontSize: CGFloat
    let titleLineLimit: Int
    let tagFrame: CGRect
    let showsTag: Bool
    let showsBadgeText: Bool

    var indicatorSize: CGFloat { ratingFrame.width }

    init(
        width: CGFloat, height: CGFloat, contentPadding: CGFloat = 4,
        hasRating: Bool = false, hasFriends: Bool = false, hasTag: Bool = false
    ) {
        let width = max(0, width)
        let height = max(0, height)
        let size: CGFloat
        switch height {
        case ..<5: size = min(4, height)
        case ..<8: size = 4 + 2 * Self.progress(height, from: 5, to: 8)
        case ..<12: size = 6 + 2 * Self.progress(height, from: 8, to: 12)
        case ..<16: size = 8 + 4 * Self.progress(height, from: 12, to: 16)
        case ..<18: size = 12
        default: size = 12 + 4 * Self.progress(height, from: 18, to: 26)
        }
        let side = min(size, width / 2)
        let inset = min(contentPadding, side / 2, max(0, (width - side * 2) / 2))
        let centeredY = (height - side) / 2
        let footerY = max(0, height - side - 4)
        let footerProgress = Self.progress(height, from: 26, to: 38)
        let indicatorY = centeredY + (footerY - centeredY) * footerProgress
        ratingFrame = CGRect(x: inset, y: indicatorY, width: side, height: side)
        friendFrame = CGRect(x: width - inset - side, y: indicatorY, width: side, height: side)

        let padding = min(contentPadding, 2)
        let verticalPadding: CGFloat = height < 20 ? 1 : 2
        showsTag = hasTag && width >= 54 && height >= 54
        tagFrame = CGRect(
            x: padding, y: verticalPadding, width: max(0, width - padding * 2), height: 11)
        let titleTop = verticalPadding + (showsTag ? tagFrame.height + 2 : 0)
        let left = hasRating ? ratingFrame.maxX + 2 : padding
        let right = hasFriends ? friendFrame.minX - 2 : width - padding
        let besideIcons = CGRect(
            x: left, y: titleTop, width: max(0, right - left),
            height: max(0, height - titleTop - verticalPadding))
        let aboveIcons = CGRect(
            x: padding, y: titleTop, width: max(0, width - padding * 2),
            height: max(0, indicatorY - 2 - titleTop))

        let above = hasRating || hasFriends ? Self.fittingTitle(in: aboveIcons) : nil
        // Two status symbols in a 48-pt column leave too little horizontal room for a name.
        let beside = hasRating && hasFriends && width < 64
            ? nil : Self.fittingTitle(in: besideIcons)
        let usesAbove: Bool
        if let above, let beside {
            // Prefer the full width above the footer; extra lines beside an icon
            // should not turn a tall card into an unnecessarily narrow text column.
            usesAbove = above.fontSize >= beside.fontSize
        } else {
            usesAbove = above != nil
        }
        if let title = usesAbove ? above : beside {
            titleFontSize = title.fontSize
            titleLineLimit = title.lines
            titleFrame = title.frame
            titleMode = usesAbove || (!hasRating && !hasFriends) ? .stacked : .inline
        } else {
            titleMode = .hidden
            titleFontSize = 8
            titleLineLimit = 1
            titleFrame = CGRect(
                x: padding, y: titleTop, width: max(0, width - padding * 2), height: 10)
        }
        showsBadgeText = side >= 12
    }

    private struct TitleFit {
        let frame: CGRect
        let fontSize: CGFloat
        let lines: Int
    }

    private static func fittingTitle(in available: CGRect) -> TitleFit? {
        for fontSize: CGFloat in [11.5, 9.5, 8] {
            let lineHeight = ceil(fontSize * 1.25)
            guard available.height >= lineHeight, available.width >= fontSize * 2.5 else {
                continue
            }
            let lines = max(1, Int((available.height + 1) / (lineHeight + 1)))
            return TitleFit(
                frame: CGRect(
                    x: available.minX, y: available.minY,
                    width: available.width, height: lineHeight * CGFloat(lines) + CGFloat(lines - 1)),
                fontSize: fontSize, lines: lines)
        }
        return nil
    }

    private static func progress(_ value: CGFloat, from start: CGFloat, to end: CGFloat) -> CGFloat {
        min(max((value - start) / (end - start), 0), 1)
    }
}

enum ScheduleTimelineEventCellDetailLevel: Int, Comparable {
    case compact
    case time
    case origin
    case discovery
    case summary

    init(width: CGFloat, height: CGFloat) {
        switch (width, height) {
        case (128..., 168...):
            self = .summary
        case (70..., 148...):
            self = .discovery
        case (64..., 104...):
            self = .origin
        case (54..., 84...):
            self = .time
        default:
            self = .compact
        }
    }

    static func < (
        lhs: ScheduleTimelineEventCellDetailLevel,
        rhs: ScheduleTimelineEventCellDetailLevel
    ) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Native display values, prepared when their source data or environment changes.
/// Zoom dimensions deliberately do not belong here.
struct ScheduleTimelineEventPresentation {
    let event: Event
    let duration: Int
    let contextPreviewState: EventContextPreviewState
    let artistName: String
    let navigationRoute: AppNavigationRoute
    let timeText: String
    let tagText: String?
    let originText: String?
    let tagsText: String?
    let summaryText: String?
    let backgroundColor: Color
    let foregroundColor: Color
    let secondaryForegroundColor: Color
    let metadataColor: Color
    let tertiaryColor: Color
    let friendBadgeText: String?
    let friendBadgeColor: Color
    let accessibilityValue: String

    init(
        event: Event, duration: Int, contextPreviewState: EventContextPreviewState,
        locale: Locale, colorScheme: ColorScheme, countryFormatter: ListFormatter
    ) {
        self.event = event
        self.duration = duration
        self.contextPreviewState = contextPreviewState
        artistName = event.artist.formattedName
        navigationRoute = .artist(
            id: event.artist.id, highlightedEventId: event.id)
        timeText = event.timeAsString
        tagText = event.tag.flatMap { $0.showsOnTimeline ? $0.localizedName(locale: locale) : nil }
        originText = Self.originText(event: event, locale: locale, formatter: countryFormatter)
        tagsText = Self.tagsText(event: event, locale: locale)
        let summary = event.artist.summary(locale: locale)
        summaryText = summary?.isEmpty == false ? summary : nil

        let isSaved = contextPreviewState.isSaved
        let isDark = colorScheme == .dark
        backgroundColor = Color.okhsl(
            h: event.artist.artistType.okhslHue,
            s: isDark ? 0.35 : 0.64,
            l: isSaved ? (isDark ? 0.75 : 0.45) : (isDark ? 0.21 : 0.85)
        ).opacity(isSaved ? 1 : (isDark ? 0.88 : 0.4))
        foregroundColor = isSaved ? (isDark ? .black : .white) : .primary.opacity(isDark ? 0.9 : 1)
        secondaryForegroundColor = isSaved ? foregroundColor : .secondary
        metadataColor = foregroundColor.opacity(isSaved ? 0.82 : (isDark ? 0.78 : 0.68))
        tertiaryColor = metadataColor.opacity(0.9)
        let friends = contextPreviewState.friendProfilesWhoSavedEvent
        if let badge = friends.first?.badge {
            let rgb = ProfileColors.shared.rgb(hue: badge.hue)
            friendBadgeColor = Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
            friendBadgeText = friends.count > 1 ? String(friends.count) : badge.initials
        } else {
            friendBadgeColor = .clear
            friendBadgeText = nil
        }
        var accessibilityParts = [timeText, event.stage.localizedName]
        if let tagText {
            accessibilityParts.append(tagText)
        }
        if isSaved {
            accessibilityParts.append(NSLocalizedString("event.saved.value.saved", comment: ""))
        }
        if contextPreviewState.artistRating < 0 {
            accessibilityParts.append(
                NSLocalizedString("schedule.event.rating.negative", comment: ""))
        } else if contextPreviewState.artistRating > 0 {
            accessibilityParts.append(
                String.localizedStringWithFormat(
                    NSLocalizedString("schedule.event.rating.value", comment: ""),
                    contextPreviewState.artistRating))
        }
        if !friends.isEmpty {
            let formatter = ListFormatter()
            formatter.locale = locale
            let names = formatter.string(from: friends.map(\.badge.displayName)) ?? ""
            accessibilityParts.append(
                String.localizedStringWithFormat(
                    NSLocalizedString("friends.detail.saved_by", comment: ""), names))
        }
        accessibilityValue = accessibilityParts.joined(separator: ", ")
    }

    private static func originText(event: Event, locale: Locale, formatter: ListFormatter)
        -> String?
    {
        let countries = localizedArtistCountries(
            rawValue: event.artist.countries,
            countryCodes: event.artist.countryCodes,
            locale: locale
        )
        let country = formatter.string(from: countries.map(\.name))

        var seenCountryCodes = Set<String>()
        let flags = countries.compactMap { country -> String? in
            guard
                let countryCode = country.countryCode,
                seenCountryCodes.insert(countryCode).inserted
            else {
                return nil
            }
            return emojiFlag(forRegionCode: countryCode)
        }
        .joined()

        let value = [flags, country]
            .compactMap { value in
                guard let value, !value.isEmpty else {
                    return nil
                }
                return value
            }
            .joined(separator: " ")
        return value.isEmpty ? nil : value
    }

    private static func tagsText(event: Event, locale: Locale) -> String? {
        var seen = Set<String>()
        let tags = event.artist.keywordLabels(locale: locale)?
            .compactMap { tag -> String? in
                let value = tag.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                guard !value.isEmpty, seen.insert(value).inserted else {
                    return nil
                }
                return value
            }
            .prefix(3)
            .joined(separator: " • ")
        return tags?.isEmpty == false ? tags : nil
    }

}

struct ScheduleTimelineEventCell: View {
    @Environment(\.festivalData) private var festivalData
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var settings: UserSettings
    let width: CGFloat
    let height: CGFloat
    let presentation: ScheduleTimelineEventPresentation
    let onToggleSaved: () -> Void

    private var event: Event { presentation.event }
    private var contextPreviewState: EventContextPreviewState { presentation.contextPreviewState }

    private var isSaved: Bool {
        contextPreviewState.isSaved
    }

    private var artistRating: Int {
        contextPreviewState.artistRating
    }

    private var artistIconName: String? {
        contextPreviewState.artistIconName
    }

    private var friendProfilesWhoSavedEvent: [SharedFestivalProfile] {
        contextPreviewState.friendProfilesWhoSavedEvent
    }

    var body: some View {
        renderContent()
            .eventContextMenu(
                event: event, state: contextPreviewState, onToggleSaved: onToggleSaved)
    }

    func renderContent() -> some View {
        let layout = ScheduleTimelineEventCellLayout(
            width: width, height: height, contentPadding: horizontalContentPadding,
            hasRating: artistRating != 0, hasFriends: presentation.friendBadgeText != nil,
            hasTag: presentation.tagText != nil)
        let shape = RoundedRectangle(cornerRadius: min(4, max(0, height) / 3), style: .continuous)
        return NavigationLink(
            value: festivalData.eventDestination(
                event, fallback: presentation.navigationRoute,
                alwaysShowDetails: settings.alwaysShowEventDetails)
        ) {
            ZStack(alignment: .topLeading) {
                if detailLevel == .compact {
                    compactContent(layout: layout)
                } else {
                    cardContent(showsTag: layout.showsTag)
                        .padding(.horizontal, horizontalContentPadding)
                        .frame(
                            width: width,
                            height: max(0, height - (showsFooterIndicators ? 24 : 0)),
                            alignment: .topLeading
                        )
                        .clipped()
                }

                statusIndicators(layout: layout)
            }
            .frame(width: max(0, width), height: max(0, height))
            .background(shape.fill(presentation.backgroundColor))
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(presentation.artistName))
        .accessibilityValue(Text(presentation.accessibilityValue))
    }

    private func compactContent(layout: ScheduleTimelineEventCellLayout) -> some View {
        ZStack(alignment: .topLeading) {
            if let text = presentation.tagText {
                tagLabel(text)
                    .frame(
                        width: layout.tagFrame.width,
                        height: layout.tagFrame.height, alignment: .topLeading)
                    .clipped()
                    .transaction { $0.animation = nil }
                    .opacity(layout.showsTag ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .linear(duration: 0.12), value: layout.showsTag)
                    .position(x: layout.tagFrame.midX, y: layout.tagFrame.midY)
                    .transaction { $0.animation = nil }
            }
            compactTitle(layout: layout)
        }
    }

    private func compactTitle(layout: ScheduleTimelineEventCellLayout) -> some View {
        // Only opacity receives an animation; font and geometry always update immediately.
        Text(presentation.artistName)
            .font(.system(size: layout.titleFontSize, weight: .medium))
            .foregroundStyle(cellForegroundColor)
            .lineLimit(layout.titleLineLimit)
            .lineSpacing(1)
            .truncationMode(.tail)
            .multilineTextAlignment(.leading)
            .frame(
                width: layout.titleFrame.width,
                height: layout.titleFrame.height, alignment: .topLeading)
            .clipped()
            .transaction { $0.animation = nil }
            .opacity(layout.titleMode == .hidden ? 0 : 1)
            .animation(
                reduceMotion ? nil : .linear(duration: 0.12),
                value: layout.titleMode == .hidden)
            .position(x: layout.titleFrame.midX, y: layout.titleFrame.midY)
            .transaction { $0.animation = nil }
    }

    @ViewBuilder
    private func cardContent(showsTag: Bool) -> some View {
        VStack(alignment: contentHorizontalAlignment, spacing: 0) {
            if showsTag, let text = presentation.tagText {
                tagLabel(text)
                    .padding(.top, 2)
            }

            VStack(alignment: contentHorizontalAlignment, spacing: 0) {
                artistName
                    .layoutPriority(2)

                if detailLevel >= .time {
                    metadataText(presentation.timeText, weight: .medium)
                        .monospacedDigit()
                        .padding(.top, 4)
                        .layoutPriority(1)
                }

                if detailLevel >= .origin, let originText = presentation.originText {
                    metadataText(
                        originText,
                        lineLimit: originLineLimit
                    )
                    .padding(.top, detailLevel >= .discovery ? 8 : 4)
                }

                if detailLevel >= .discovery, let tagsText = presentation.tagsText {
                    metadataText(tagsText, weight: .medium, lineLimit: 2)
                        .padding(.top, 8)
                }

                if detailLevel >= .summary, let summaryText = presentation.summaryText {
                    Text(summaryText)
                        .font(.system(size: 10))
                        .foregroundStyle(tertiaryForegroundColor)
                        .lineLimit(summaryLineLimit)
                        .lineSpacing(1.5)
                        .multilineTextAlignment(contentTextAlignment)
                        .frame(
                            maxWidth: .infinity,
                            alignment: contentFrameAlignment
                        )
                        .padding(.top, 8)
                }
            }
            .padding(.top, showsTag ? 2 : detailedContentTopPadding)

            Spacer(minLength: 0)
        }
    }

    private func tagLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: .semibold))
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
            .foregroundStyle(tagForegroundColor)
            .textCase(.uppercase)
            .lineLimit(1)
            .multilineTextAlignment(contentTextAlignment)
    }

    private var artistName: some View {
        Text(presentation.artistName)
            .font(
                .system(
                    size: usesLeadingLayout ? 13 : 11.5,
                    weight: usesLeadingLayout ? .semibold : .medium
                )
            )
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
            .foregroundStyle(cellForegroundColor)
            .lineLimit(2)
            .lineSpacing(1)
            .truncationMode(.tail)
            .multilineTextAlignment(contentTextAlignment)
            .padding(.vertical, 0.5)
    }

    private func metadataText(
        _ text: String,
        weight: Font.Weight = .regular,
        lineLimit: Int = 1
    ) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: weight))
            .foregroundStyle(metadataForegroundColor)
            .lineLimit(lineLimit)
            .lineSpacing(1)
            .multilineTextAlignment(contentTextAlignment)
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
    }

    private var detailLevel: ScheduleTimelineEventCellDetailLevel {
        ScheduleTimelineEventCellDetailLevel(width: width, height: height)
    }

    private var usesLeadingLayout: Bool {
        detailLevel >= .origin
    }

    private var contentHorizontalAlignment: HorizontalAlignment {
        .leading
    }

    private var contentFrameAlignment: Alignment {
        .leading
    }

    private var contentTextAlignment: TextAlignment {
        .leading
    }

    private var horizontalContentPadding: CGFloat {
        switch detailLevel {
        case .compact, .time:
            return 4
        case .origin, .discovery, .summary:
            return 8
        }
    }

    private var detailedContentTopPadding: CGFloat {
        detailLevel >= .discovery ? 8 : 6
    }

    private var summaryLineLimit: Int {
        height >= 210 ? 4 : 2
    }

    private var originLineLimit: Int {
        detailLevel >= .discovery ? 2 : 1
    }

    private func statusIndicators(layout: ScheduleTimelineEventCellLayout) -> some View {
        ZStack(alignment: .topLeading) {
            if artistRating != 0 {
                Group {
                    if artistRating > 0 {
                        CompactRatingGlyph(
                            rating: artistRating, iconName: settings.likeIcon,
                            color: isSaved ? cellForegroundColor : .red,
                            size: layout.indicatorSize * 0.75,
                            spread: layout.indicatorSize * 0.125,
                            haloColor: .clear)
                    } else {
                        ArtistRatingSymbol(rating: artistRating, iconName: artistIconName)
                            .font(.system(size: layout.indicatorSize * 0.75))
                            .foregroundStyle(cellSecondaryForegroundColor)
                    }
                }
                .frame(width: layout.indicatorSize, height: layout.indicatorSize)
                .clipped()
                .position(x: layout.ratingFrame.midX, y: layout.ratingFrame.midY)
            }

            if let text = presentation.friendBadgeText {
                Circle()
                    .fill(presentation.friendBadgeColor.gradient)
                    .overlay {
                        Text(text)
                            .font(
                                .system(
                                    size: layout.indicatorSize * 4 / 9,
                                    weight: .medium, design: .rounded)
                            )
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .transaction { $0.animation = nil }
                            .opacity(layout.showsBadgeText ? 1 : 0)
                            .animation(
                                reduceMotion ? nil : .linear(duration: 0.12),
                                value: layout.showsBadgeText)
                    }
                    .frame(width: layout.indicatorSize, height: layout.indicatorSize)
                    .position(x: layout.friendFrame.midX, y: layout.friendFrame.midY)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transaction { $0.animation = nil }
    }

    private var showsFooterIndicators: Bool {
        artistRating != 0 || !friendProfilesWhoSavedEvent.isEmpty
    }

    private var cellForegroundColor: Color { presentation.foregroundColor }
    private var cellSecondaryForegroundColor: Color { presentation.secondaryForegroundColor }
    private var metadataForegroundColor: Color { presentation.metadataColor }
    private var tertiaryForegroundColor: Color { presentation.tertiaryColor }
    private var tagForegroundColor: Color { presentation.tertiaryColor }

}

#if DEBUG
    private struct ScheduleTimelineEventCellPreviewCase: Identifiable {
        let title: String
        let event: Event
        let isSaved: Bool
        let artistRating: Int
        let artistIconName: String?
        let friendProfilesWhoSavedEvent: [SharedFestivalProfile]

        var id: String {
            title
        }
    }

    private struct ScheduleTimelineEventCellPreview: View {
        @Environment(\.locale) private var locale
        @Environment(\.colorScheme) private var colorScheme
        let previewCase: ScheduleTimelineEventCellPreviewCase
        let size: CGSize

        var body: some View {
            let formatter = ListFormatter()
            formatter.locale = locale
            return ScheduleTimelineEventCell(
                width: size.width,
                height: size.height,
                presentation: ScheduleTimelineEventPresentation(
                    event: previewCase.event, duration: 60,
                    contextPreviewState: EventContextPreviewState(
                        isSaved: previewCase.isSaved,
                        artistRating: previewCase.artistRating,
                        artistIconName: previewCase.artistIconName,
                        friendProfilesWhoSavedEvent:
                            previewCase.friendProfilesWhoSavedEvent,
                        artistNote: nil,
                        isArtistSummaryEnabled: true
                    ),
                    locale: locale, colorScheme: colorScheme, countryFormatter: formatter
                ),
                onToggleSaved: {}
            )
        }
    }

    struct ScheduleTimelineEventCell_Previews: PreviewProvider {
        private struct PreviewVariant: Identifiable {
            let title: String
            let artistType: ArtistType
            let isSaved: Bool
            let hasTag: Bool
            let artistRating: Int
            let friendSaveCount: Int

            var id: String {
                title
            }
        }

        private static let variants: [PreviewVariant] = [
            PreviewVariant(
                title: "Ohne Status",
                artistType: .stage,
                isSaved: false,
                hasTag: false,
                artistRating: 0,
                friendSaveCount: 0
            ),
            PreviewVariant(
                title: "Gemerkt · Tag · ♥ · Freund",
                artistType: .stage,
                isSaved: true,
                hasTag: true,
                artistRating: 1,
                friendSaveCount: 1
            ),
            PreviewVariant(
                title: "Tag · ♥♥",
                artistType: .dance,
                isSaved: false,
                hasTag: true,
                artistRating: 2,
                friendSaveCount: 0
            ),
            PreviewVariant(
                title: "Gemerkt · 2 Freunde",
                artistType: .dance,
                isSaved: true,
                hasTag: false,
                artistRating: 0,
                friendSaveCount: 2
            ),
            PreviewVariant(
                title: "1 Freund",
                artistType: .street,
                isSaved: false,
                hasTag: false,
                artistRating: 0,
                friendSaveCount: 1
            ),
            PreviewVariant(
                title: "Gemerkt · Tag · ♥♥♥ · 2 Freunde",
                artistType: .street,
                isSaved: true,
                hasTag: true,
                artistRating: 3,
                friendSaveCount: 2
            ),
            PreviewVariant(
                title: "Nur Tag",
                artistType: .other,
                isSaved: false,
                hasTag: true,
                artistRating: 0,
                friendSaveCount: 0
            ),
            PreviewVariant(
                title: "Gemerkt · negativ · Freund",
                artistType: .other,
                isSaved: true,
                hasTag: false,
                artistRating: -1,
                friendSaveCount: 1
            ),
        ]

        private static let visibleTag = Tag(
            id: 9001,
            germanName: "Workshop",
            englishName: "Workshop"
        )

        private static let friendProfiles = [
            SharedFestivalProfile(
                id: "timeline-maya",
                title: "Maya's picks",
                ownerName: "Maya",
                badgeName: "Maya",
                badgeHue: 345,
                festivalYear: DataStore.year,
                savedEventIDs: [],
                artistPreferences: []
            ),
            SharedFestivalProfile(
                id: "timeline-sam",
                title: "Sam's weekend",
                ownerName: "Sam",
                badgeName: "Sam",
                badgeHue: 165,
                festivalYear: DataStore.year,
                savedEventIDs: [],
                artistPreferences: []
            ),
            SharedFestivalProfile(
                id: "timeline-jo",
                title: "Jo's route",
                ownerName: "Jo",
                badgeName: "Jo",
                badgeHue: 75,
                festivalYear: DataStore.year,
                savedEventIDs: [],
                artistPreferences: []
            ),
        ]

        private static func previewArtist(
            artistType: ArtistType,
            id: Int,
            name: String
        ) -> Artist {
            var groups = Artist.example.groupIDs
            groups["artist-kind"] = [String(artistType.rawValue)]
            return Artist(
                id: id, name: name, isListed: !Artist.example.hiddenFromArtistList,
                details: Artist.example.details, groupIDs: groups,
                summaries: Artist.example.localizedSummaries)
        }

        private static func exampleEvent(
            variant: PreviewVariant,
            id: Int,
            dayInJuly: Int
        ) -> Event {
            Event(
                id: id,
                dayInJuly: dayInJuly,
                timeAsString: "17:00",
                stage: .example,
                artist: previewArtist(
                    artistType: variant.artistType,
                    id: id,
                    name: previewArtistName(for: variant)
                ),
                tag: variant.hasTag ? visibleTag : nil
            )
        }

        private static func previewArtistName(for variant: PreviewVariant) -> String {
            switch variant.artistType {
            case .stage:
                return variant.isSaved ? "La Vespa Cougourdon Ourchestra" : "KaLeMeTe"
            case .dance:
                return "Thüringer Folkloretanzensemble"
            case .street:
                return variant.isSaved ? "Marla Moya" : "Makatumbe"
            case .other:
                return variant.isSaved ? "Skizzen einer Reise" : "Songwriting im Gespräch"
            }
        }

        private static func previewCase(
            variant: PreviewVariant,
            index: Int
        ) -> ScheduleTimelineEventCellPreviewCase {
            let event = exampleEvent(
                variant: variant,
                id: 9200 + index,
                dayInJuly: 3 + index / 4
            )

            return ScheduleTimelineEventCellPreviewCase(
                title: variant.title,
                event: event,
                isSaved: variant.isSaved,
                artistRating: variant.artistRating,
                artistIconName: variant.artistRating < 0
                    ? "questionmark.circle.fill"
                    : nil,
                friendProfilesWhoSavedEvent: Array(
                    friendProfiles.prefix(variant.friendSaveCount)
                )
            )
        }

        private static var previewCases: [ScheduleTimelineEventCellPreviewCase] {
            variants.enumerated().map { index, variant in
                previewCase(variant: variant, index: index)
            }
        }

        // Dimensions are in points, including the extremes from the schedule screenshots.
        private static func matrix(
            sizes: [CGSize], cases: [ScheduleTimelineEventCellPreviewCase], title: String
        ) -> some View {
            let rowHeight = max(48, sizes.map(\.height).max() ?? 0)
            let width = 142 + sizes.reduce(0) { $0 + $1.width + 12 }
            // Extra canvas space prevents navigation-host insets from cropping the last row.
            let height = 48 + CGFloat(cases.count) * (rowHeight + 12) + 128
            return NavigationStack {
                Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        Text("Zustand")
                            .frame(width: 110, alignment: .leading)
                        ForEach(sizes.indices, id: \.self) { index in
                            Text("\(Int(sizes[index].width)) × \(Int(sizes[index].height))")
                                .frame(width: sizes[index].width, alignment: .leading)
                        }
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)

                    ForEach(cases) { previewCase in
                        GridRow {
                            Text(previewCase.title)
                                .font(.caption2)
                                .frame(width: 110, height: rowHeight, alignment: .topLeading)
                            ForEach(sizes.indices, id: \.self) { index in
                                ScheduleTimelineEventCellPreview(
                                    previewCase: previewCase, size: sizes[index])
                                    .frame(
                                        height: rowHeight,
                                        alignment: .topLeading)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                #if os(iOS)
                    .toolbar(.hidden, for: .navigationBar)
                #endif
            }
            .ignoresSafeArea()
            .frame(width: width, height: height)
            .previewMockEnvironment(suiteName: "ScheduleTimelineEventCellPreview")
            .environment(\.locale, Locale(identifier: "de_DE"))
            .previewLayout(.sizeThatFits)
            .previewDisplayName(title)
        }

        @ViewBuilder
        static func overview(_ index: Int) -> some View {
            switch index {
            case 0:
                matrix(
                    sizes: [
                        CGSize(width: 48, height: 62), CGSize(width: 60, height: 60),
                        CGSize(width: 60, height: 90), CGSize(width: 142, height: 26),
                        CGSize(width: 142, height: 90),
                    ],
                    cases: previewCases, title: "01 · Schmal und Standard")
            case 1:
                matrix(
                    sizes: [
                        CGSize(width: 142, height: 5), CGSize(width: 48, height: 5),
                        CGSize(width: 48, height: 12), CGSize(width: 48, height: 19),
                        CGSize(width: 142, height: 19), CGSize(width: 48, height: 26),
                    ],
                    cases: previewCases, title: "02 · Flach und schmal")
            case 2:
                matrix(
                    sizes: [
                        CGSize(width: 64, height: 104), CGSize(width: 70, height: 148),
                        CGSize(width: 128, height: 168),
                    ],
                    cases: Array(previewCases.prefix(4)), title: "03 · Detailstufen A")
            default:
                matrix(
                    sizes: [
                        CGSize(width: 64, height: 104), CGSize(width: 70, height: 148),
                        CGSize(width: 128, height: 168),
                    ],
                    cases: Array(previewCases.suffix(4)), title: "04 · Detailstufen B")
            }
        }

        static var previews: some View {
            Group {
                overview(0)
                overview(1)
                overview(2)
                overview(3)
            }
        }
    }
#endif
