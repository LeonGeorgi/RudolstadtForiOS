import SwiftUI

struct NewsRowContent: View {
    let title: String
    let summary: String
    let timestamp: String
    let isRead: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .foregroundStyle(.blue)
                .frame(width: 10, height: 10)
                .padding(.top, 5)
                .opacity(isRead ? 0 : 1)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .lineLimit(2)
                Text(summary)
                    .lineLimit(2)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(timestamp)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
