import SwiftUI

struct FriendSectionLinkLabel: View {
    let title: Text

    var body: some View {
        HStack(spacing: 7) {
            title
                .font(.title2.bold())
                .foregroundStyle(.primary)
            Image(systemName: "chevron.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

