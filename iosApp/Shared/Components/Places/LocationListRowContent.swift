import SwiftUI

struct LocationListRowContent<Icon: View>: View {
    let title: String
    let note: String?
    @ViewBuilder let icon: () -> Icon

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                if let note = note {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
            }
        } icon: {
            icon()
        }
    }
}
