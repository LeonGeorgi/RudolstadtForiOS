import Foundation
import RudolstadtCore
import SwiftUI

/// Native display values, prepared when their source data or environment changes.
/// Zoom dimensions deliberately do not belong here.
struct ScheduleTimelineEventPresentation: Identifiable {
    let event: Event
    let duration: Int
    let contextPreviewState: EventContextPreviewState
    let navigationRoute: AppNavigationRoute
    let tileData: ScheduleEventTileData
    let accessibilityValue: String

    var id: Int { event.id }

    init(
        event: Event, duration: Int, contextPreviewState: EventContextPreviewState,
        locale: Locale, colorScheme: ColorScheme, countryFormatter: ListFormatter
    ) {
        self.event = event
        self.duration = duration
        self.contextPreviewState = contextPreviewState
        let artistName = event.artist.formattedName
        navigationRoute = .artist(
            id: event.artist.id, highlightedEventId: event.id)
        let timeText = event.timeAsString
        let tagText = event.tag.flatMap { $0.showsOnTimeline ? $0.localizedName(locale: locale) : nil }
        let originText = Self.originText(event: event, locale: locale, formatter: countryFormatter)
        let tagsText = Self.tagsText(event: event, locale: locale)
        let summary = event.artist.summary(locale: locale)
        let summaryText = summary?.isEmpty == false ? summary : nil

        let isSaved = contextPreviewState.isSaved
        let isDark = colorScheme == .dark
        let backgroundColor = Color.okhsl(
            h: event.artist.artistType.okhslHue,
            s: isDark ? 0.35 : 0.64,
            l: isSaved ? (isDark ? 0.75 : 0.45) : (isDark ? 0.21 : 0.85)
        ).opacity(isSaved ? 1 : (isDark ? 0.88 : 0.4))
        let foregroundColor: Color = isSaved ? (isDark ? .black : .white) : .primary.opacity(isDark ? 0.9 : 1)
        let secondaryForegroundColor: Color = isSaved ? foregroundColor : .secondary
        let metadataColor = foregroundColor.opacity(isSaved ? 0.82 : (isDark ? 0.78 : 0.68))
        let tertiaryColor = metadataColor.opacity(0.9)
        let friends = contextPreviewState.friendProfilesWhoSavedEvent
        let friendBadgeText: String?
        let friendBadgeColor: Color
        if let badge = friends.first?.badge {
            let rgb = ProfileColors.shared.rgb(hue: badge.hue)
            friendBadgeColor = Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
            friendBadgeText = friends.count > 1 ? String(friends.count) : badge.initials
        } else {
            friendBadgeColor = .clear
            friendBadgeText = nil
        }
        tileData = ScheduleEventTileData(
            artistName: artistName, timeText: timeText, tagText: tagText,
            originText: originText, tagsText: tagsText, summaryText: summaryText,
            backgroundColor: backgroundColor, foregroundColor: foregroundColor,
            secondaryForegroundColor: secondaryForegroundColor, metadataColor: metadataColor,
            tertiaryColor: tertiaryColor, isSaved: isSaved,
            rating: contextPreviewState.artistRating, ratingIconName: contextPreviewState.artistIconName,
            friendBadgeText: friendBadgeText, friendBadgeColor: friendBadgeColor)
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
    @EnvironmentObject private var settings: UserSettings
    let width: CGFloat
    let height: CGFloat
    let presentation: ScheduleTimelineEventPresentation
    let onToggleSaved: () -> Void

    var body: some View {
        NavigationLink(
            value: festivalData.eventDestination(
                presentation.event, fallback: presentation.navigationRoute,
                alwaysShowDetails: settings.alwaysShowEventDetails)
        ) {
            ScheduleEventTile(
                width: width, height: height, data: presentation.tileData,
                likeIconName: settings.likeIcon)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(presentation.tileData.artistName))
        .accessibilityValue(Text(presentation.accessibilityValue))
        .eventContextMenu(
            event: presentation.event, state: presentation.contextPreviewState,
            onToggleSaved: onToggleSaved)
    }
}
