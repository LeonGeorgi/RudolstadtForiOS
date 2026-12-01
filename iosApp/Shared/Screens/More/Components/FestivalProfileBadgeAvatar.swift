import SwiftUI
import RudolstadtCore

extension FestivalProfileBadge {
    var displayData: ProfileBadgeData {
        let rgb = ProfileColors.shared.rgb(hue: hue)
        return ProfileBadgeData(
            displayName: displayName, initials: initials,
            fillColor: Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1))
    }
}

struct FestivalProfileBadgeAvatar: View {
    let badge: FestivalProfileBadge
    var diameter: CGFloat = 44

    var body: some View {
        ProfileBadgeAvatar(data: badge.displayData, diameter: diameter)
    }
}
