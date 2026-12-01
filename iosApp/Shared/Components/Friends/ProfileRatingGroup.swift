import SwiftUI

struct ProfileActivityEntry: Identifiable {
    let id: String
    let badge: ProfileBadgeData
    let activity: ProfileActivityBadge.Activity

    var isSavedEvent: Bool {
        if case .savedEvent = activity { return true }
        return false
    }
}

struct ProfileRatingGroup: View {
    let entries: [ProfileActivityEntry]
    let remainingCount: Int
    let style: ProfileBadgeStyle
    let backgroundColor: Color
    let detailBackgroundColor: Color

    var body: some View {
        HStack(spacing: style == .detailInline ? -4 : -2) {
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                ProfileActivityBadge(
                    badge: entry.badge, activity: entry.activity,
                    style: style, backgroundColor: backgroundColor
                )
                .zIndex(Double(entries.count - index))
            }
            if remainingCount > 0 {
                ProfileOverflowBadge(
                    count: remainingCount, style: style,
                    backgroundColor: backgroundColor, detailBackgroundColor: detailBackgroundColor,
                    accessibilityText: "")
            }
        }
    }
}
