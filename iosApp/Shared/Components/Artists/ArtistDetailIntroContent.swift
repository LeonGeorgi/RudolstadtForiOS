import SwiftUI

struct ArtistDetailIntroContent: View {
    let summary: String?
    let note: String?
    let topPadding: CGFloat
    var onEditNote: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    introText

                    noteBlock.frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    introText.frame(maxWidth: .infinity, alignment: .leading).layoutPriority(1)

                    noteBlock
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, topPadding)
    }

    private var noteBlock: some View {
        ArtistNoteBlock(
            note: note, showsAddLabel: summary?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true,
            onEdit: onEditNote)
    }

    @ViewBuilder private var introText: some View {
        if let summary {
            Text(summary).font(.title3.weight(.semibold)).foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

}
