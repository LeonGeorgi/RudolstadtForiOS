import Foundation
import SwiftUI

struct FriendArtistRatingSummary: Equatable {
    struct Entry: Identifiable, Equatable {
        let profileID: String
        let badge: FestivalProfileBadge
        let preference: FestivalArtistPreference

        var id: String {
            profileID
        }
    }

    let entries: [Entry]

    var visibleEntries: [Entry] {
        Array(entries.prefix(3))
    }

    var remainingCount: Int {
        max(0, entries.count - 3)
    }

    func badgeZIndex(at index: Int) -> Double {
        Double(visibleEntries.count - index)
    }
}

struct FriendArtistRatingsBubble: View {
    typealias Style = ProfileBadgeStyle

    let summary: FriendArtistRatingSummary
    var style: Style = .capsule

    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        ProfileRatingGroup(
            entries: summary.visibleEntries.map {
                ProfileActivityEntry(id: $0.id, badge: $0.badge.displayData,
                    activity: $0.preference.badgeActivity(fallbackPositiveIcon: settings.likeIcon))
            },
            remainingCount: summary.remainingCount, style: style,
            backgroundColor: Color(.systemBackground),
            detailBackgroundColor: Color(.secondarySystemBackground))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityText))
    }

    private var accessibilityText: String {
        let ratingDescriptions = summary.entries.map { entry in
            accessibilityDescription(for: entry)
        }

        return String.localizedStringWithFormat(
            NSLocalizedString(
                "artist.friend_ratings.accessibility.format",
                comment: "Accessible summary of friend artist ratings"
            ),
            ratingDescriptions.joined(separator: ", ")
        )
    }

    private func accessibilityDescription(
        for entry: FriendArtistRatingSummary.Entry
    ) -> String {
        let preference = entry.preference
        if preference.rating > 0 {
            let key = preference.rating == 1
                ? "artist.friend_rating.hearts.one"
                : "artist.friend_rating.hearts.other"
            return String.localizedStringWithFormat(
                NSLocalizedString(key, comment: "A friend's artist rating"),
                entry.badge.displayName,
                preference.rating
            )
        }

        return String.localizedStringWithFormat(
            NSLocalizedString(
                "artist.friend_rating.marker",
                comment: "A friend's alternative artist rating"
            ),
            entry.badge.displayName,
            localizedIconDescription(preference.iconName)
        )
    }

    private func localizedIconDescription(_ iconName: String?) -> String {
        guard let iconName else {
            return NSLocalizedString(
                "artist.icon.other",
                comment: "Generic alternative artist rating"
            )
        }

        let key = "artist.icon.\(iconName)"
        let localizedDescription = NSLocalizedString(
            key,
            comment: "Alternative artist rating"
        )
        guard localizedDescription != key else {
            return NSLocalizedString(
                "artist.icon.other",
                comment: "Generic alternative artist rating"
            )
        }
        return localizedDescription
    }
}

struct FriendActivityBadge: View {
    enum Activity {
        case rating(FestivalArtistPreference)
        case savedEvent
    }

    let badge: FestivalProfileBadge
    let activity: Activity
    let style: FriendArtistRatingsBubble.Style
    var diameter: CGFloat? = nil
    var borderOpacity = 1.0
    var activityOpacity = 1.0
    @EnvironmentObject private var settings: UserSettings

    private var displayActivity: ProfileActivityBadge.Activity {
        switch activity {
        case .savedEvent: return .savedEvent
        case .rating(let preference):
            return preference.badgeActivity(fallbackPositiveIcon: settings.likeIcon)
        }
    }

    var body: some View {
        ProfileActivityBadge(
            badge: badge.displayData, activity: displayActivity, style: style,
            backgroundColor: Color(.systemBackground), diameter: diameter,
            borderOpacity: borderOpacity, activityOpacity: activityOpacity)
    }
}

struct FriendArtistRemainingCountBadge: View {
    let count: Int
    let style: FriendArtistRatingsBubble.Style

    var body: some View {
        ProfileOverflowBadge(
            count: count, style: style,
            backgroundColor: Color(.systemBackground),
            detailBackgroundColor: Color(.secondarySystemBackground),
            accessibilityText: accessibilityLabel)
    }

    private var accessibilityLabel: String {
        let key = count == 1
            ? "artist.friend_ratings.remaining.one"
            : "artist.friend_ratings.remaining.other"
        return String.localizedStringWithFormat(
            NSLocalizedString(key, comment: "More friend artist ratings"), count)
    }
}

// Keep settings access lazy: saved events and explicit icons need no fallback.
extension FestivalArtistPreference {
    func badgeActivity(fallbackPositiveIcon: @autoclosure () -> String) -> ProfileActivityBadge.Activity {
        .rating(value: rating,
                iconName: iconName ?? (rating > 0 ? fallbackPositiveIcon() : "hand.thumbsdown.fill"))
    }
}
