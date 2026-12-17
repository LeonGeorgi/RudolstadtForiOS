import SwiftUI

struct ProfileBadgeData {
    let displayName: String
    let initials: String
    let fillColor: Color
}

enum ProfileBadgeStyle: CaseIterable, Hashable {
    case capsule
    case plainInline
    case detailInline
}

struct ProfileBadgeAvatar: View {
    let data: ProfileBadgeData
    var diameter: CGFloat = 44
    var showsInitials = true

    var body: some View {
        Text(data.initials)
            .font(.system(size: diameter * 4 / 9, weight: .medium, design: .rounded))
            .foregroundStyle(.white)
            .lineLimit(1)
            .opacity(showsInitials ? 1 : 0)
            .frame(width: diameter, height: diameter)
            .background {
                if #available(iOS 16.0, macOS 13.0, *) {
                    Circle().fill(data.fillColor.gradient)
                } else {
                    Circle().fill(data.fillColor)
                }
            }
            .accessibilityLabel(Text("\(data.displayName) badge"))
    }
}

struct ProfileActivityBadge: View {
    enum Activity {
        case rating(value: Int, iconName: String)
        case savedEvent
    }

    let badge: ProfileBadgeData
    let activity: Activity
    let style: ProfileBadgeStyle
    let backgroundColor: Color
    var diameter: CGFloat? = nil
    var borderOpacity = 1.0
    var activityOpacity = 1.0

    private var badgeDiameter: CGFloat {
        if let diameter { return diameter }
        switch style {
        case .capsule:
            return 22
        case .plainInline:
            return 20
        case .detailInline:
            return 24
        }
    }

    private var borderLineWidth: CGFloat {
        style == .detailInline ? 1 : 1.5
    }

    private var activityOffset: CGFloat {
        style == .detailInline ? 2 : 3
    }

    private var activityScale: CGFloat {
        guard badgeDiameter < 24 else { return 1 }
        return (badgeDiameter / 2) / activityDiameter
    }

    private var activityVerticalOffset: CGFloat {
        guard badgeDiameter < 24 else { return activityOffset }
        // Keep the top of the activity dot below the initials in compact badges.
        return badgeDiameter / 4
    }

    private var activityDiameter: CGFloat {
        switch style {
        case .capsule:
            return 14
        case .plainInline:
            return 13
        case .detailInline:
            return 12
        }
    }

    var body: some View {
        ProfileBadgeAvatar(
            data: badge,
            diameter: badgeDiameter
        )
        .overlay {
            Circle()
                .strokeBorder(backgroundColor, lineWidth: borderLineWidth)
                .opacity(borderOpacity)
        }
        .overlay(alignment: .bottomTrailing) {
            ZStack {
                Circle()
                    .fill(backgroundColor)
                    .overlay {
                        Circle()
                            .strokeBorder(backgroundColor, lineWidth: 1)
                    }

                switch activity {
                case .rating(let value, let iconName):
                    ProfilePreferenceGlyph(rating: value, iconName: iconName, style: style)
                case .savedEvent:
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Color.primary)
                }
            }
            .frame(width: activityDiameter, height: activityDiameter)
            .scaleEffect(activityScale)
            .frame(width: activityDiameter * activityScale, height: activityDiameter * activityScale)
            .opacity(activityOpacity)
            .offset(x: activityOffset, y: activityVerticalOffset)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(badge.displayName))
    }
}

struct ProfileOverflowBadge: View {
    let count: Int
    let style: ProfileBadgeStyle

    let backgroundColor: Color
    let detailBackgroundColor: Color
    let accessibilityText: String

    private var badgeDiameter: CGFloat {
        switch style {
        case .capsule:
            return 22
        case .plainInline:
            return 20
        case .detailInline:
            return 24
        }
    }

    var body: some View {
        Text("+\(count)")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(.secondary)
            .frame(width: badgeDiameter, height: badgeDiameter)
            .background {
                if style == .detailInline {
                    Circle().fill(detailBackgroundColor)
                } else {
                    Circle().fill(.thinMaterial)
                }
            }
            .overlay {
                Circle()
                    .strokeBorder(backgroundColor, lineWidth: 1.5)
            }
            .accessibilityLabel(Text(accessibilityText))
    }

}

private struct ProfilePreferenceGlyph: View {
    let rating: Int
    let iconName: String
    let style: ProfileBadgeStyle

    var body: some View {
        if rating > 0 {
            CompactRatingGlyph(
                rating: rating, iconName: iconName, color: .red,
                size: 6.4, spread: style == .detailInline ? 1.7 : 1.8)
        } else {
            Image(systemName: iconName)
                .font(.system(size: 6.5, weight: .heavy))
                .foregroundStyle(.secondary)
        }
    }
}
