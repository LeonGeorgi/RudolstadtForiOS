import SwiftUI

struct ProfileListRowContent: View {
    let badge: ProfileBadgeData
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            ProfileBadgeAvatar(
                data: badge,
                diameter: 42
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(badge.displayName)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
