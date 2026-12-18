import Foundation
import SwiftUI

struct FriendArtistRatingSummary: Equatable {
    struct Entry: Identifiable, Equatable {
        let profileID: String
        let badge: FestivalProfileBadge
        let preference: FestivalArtistPreference

        var id: String { profileID }
    }

    let entries: [Entry]

    var visibleEntries: [Entry] { Array(entries.prefix(3)) }

    var remainingCount: Int { max(0, entries.count - 3) }

    var remainingLabel: String {
        let key = remainingCount == 1
            ? "artist.friend_ratings.remaining.one" : "artist.friend_ratings.remaining.other"
        return String.localizedStringWithFormat(
            NSLocalizedString(key, comment: "More friend artist ratings"), remainingCount)
    }

    func badgeZIndex(at index: Int) -> Double { Double(visibleEntries.count - index) }
}

struct FriendArtistRatingsBubble: View {
    let summary: FriendArtistRatingSummary
    var style: ProfileBadgeStyle = .capsule

    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        ProfileRatingGroup(
            entries: summary.visibleEntries.map {
                ProfileActivityEntry(
                    id: $0.id, badge: $0.badge.displayData,
                    activity: $0.preference.badgeActivity(fallbackPositiveIcon: settings.likeIcon))
            }, remainingCount: summary.remainingCount, style: style,
            backgroundColor: Color(.systemBackground),
            detailBackgroundColor: Color(.secondarySystemBackground)
        )
        .accessibilityElement(children: .ignore).accessibilityLabel(Text(accessibilityText))
    }

    private var accessibilityText: String {
        let ratingDescriptions = summary.entries.map { entry in accessibilityDescription(for: entry) }

        return String.localizedStringWithFormat(
            NSLocalizedString(
                "artist.friend_ratings.accessibility.format",
                comment: "Accessible summary of friend artist ratings"),
            ratingDescriptions.joined(separator: ", "))
    }

    private func accessibilityDescription(for entry: FriendArtistRatingSummary.Entry) -> String {
        let preference = entry.preference
        if preference.rating > 0 {
            let key =
                preference.rating == 1
                ? "artist.friend_rating.hearts.one" : "artist.friend_rating.hearts.other"
            return String.localizedStringWithFormat(
                NSLocalizedString(key, comment: "A friend's artist rating"), entry.badge.displayName,
                preference.rating)
        }

        return String.localizedStringWithFormat(
            NSLocalizedString("artist.friend_rating.marker", comment: "A friend's alternative artist rating"),
            entry.badge.displayName, ArtistRatingOptions.localizedAlternativeLabel(for: preference.iconName))
    }
}

// Keep settings access lazy: saved events and explicit icons need no fallback.
extension FestivalArtistPreference {
    func badgeActivity(fallbackPositiveIcon: @autoclosure () -> String) -> ProfileActivityBadge.Activity {
        .rating(
            value: rating,
            iconName: iconName ?? (rating > 0 ? fallbackPositiveIcon() : "hand.thumbsdown.fill"))
    }
}
