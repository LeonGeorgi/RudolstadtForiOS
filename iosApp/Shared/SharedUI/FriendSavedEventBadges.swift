import SwiftUI

struct FriendSavedEventBadges: View {
    typealias Style = SavedProfileBadgeGroup.Style
    let eventID: Int
    let profiles: [SharedFestivalProfile]
    var style: Style = .capsule

    private var content: SavedProfileBadgeGroup {
        SavedProfileBadgeGroup(
            eventID: eventID,
            entries: profiles.map {
                ProfileActivityEntry(id: $0.id, badge: $0.badge.displayData, activity: .savedEvent)
            },
            backgroundColor: Color(.systemBackground), accessibilityText: accessibilityText, style: style)
    }

    var body: some View { content }
    var overlayAlignment: Alignment { content.overlayAlignment }

    private var accessibilityText: String {
        let names = ListFormatter.localizedString(byJoining: profiles.map(\.badge.displayName))
        return String.localizedStringWithFormat(
            NSLocalizedString("friends.detail.saved_by", comment: "Friends who saved this event"), names)
    }
}
