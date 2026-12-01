import SwiftUI

struct EventContextPreviewData {
    enum Rating {
        case positive(value: Int, iconName: String)
        case negative(iconName: String)
    }

    let artistName: String
    let time: String
    let stageName: String
    var tag: String? = nil
    var note: String? = nil
    var summary: String? = nil
    var rating: Rating? = nil
    var isSaved = false
    let tintColor: Color
}

struct EventContextPreviewContent<Artwork: View, FriendBadges: View>: View {
    let data: EventContextPreviewData
    let friendBadges: FriendBadges?
    @ViewBuilder let artwork: () -> Artwork

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var previewWidth: CGFloat { dynamicTypeSize.isAccessibilitySize ? 300 : 272 }
    private var imageHeight: CGFloat { dynamicTypeSize.isAccessibilitySize ? 132 : 150 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            artwork()
                .frame(width: previewWidth, height: imageHeight)
                .clipped()

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 12) {
                    Text(data.artistName)
                        .font(.title3.weight(.semibold))
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)

                    HStack(spacing: 8) {
                        if let rating = data.rating {
                            ratingSymbol(rating)
                        }

                        if data.isSaved {
                            Image(systemName: "bookmark.fill")
                                .foregroundStyle(data.tintColor)
                                .accessibilityLabel(Text("event.saved.value.saved"))
                        }
                    }
                    .fixedSize()
                }

                scheduleMetadata
                    .padding(.top, 6)

                if let tag = data.tag {
                    Text(tag)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(data.tintColor)
                        .lineLimit(1)
                        .padding(.top, 6)
                }

                if let note = data.note {
                    noteRow(note)
                }

                if let summary = data.summary {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .padding(.top, 10)
                }

                if let friendBadges {
                    HStack(spacing: 6) {
                        Image(systemName: "person.2.fill")
                            .accessibilityHidden(true)

                        Text("event.saved-by-friends")
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        friendBadges
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 10)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .frame(width: previewWidth)
        .background(backgroundColor)
    }

    private var backgroundColor: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    private var scheduleMetadata: some View {
        HStack(spacing: 5) {
            Text(data.time)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .fixedSize(horizontal: true, vertical: false)

            Text("·")
                .foregroundStyle(.tertiary)

            Text(data.stageName)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func noteRow(_ note: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "note.text")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text(note)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(note))
    }

    @ViewBuilder
    private func ratingSymbol(_ rating: EventContextPreviewData.Rating) -> some View {
        switch rating {
        case let .negative(iconName):
            Image(systemName: iconName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
        case let .positive(value, iconName):
            CompactRatingGlyph(rating: value, iconName: iconName, color: .red, size: 13, spread: 4)
        }
    }
}
