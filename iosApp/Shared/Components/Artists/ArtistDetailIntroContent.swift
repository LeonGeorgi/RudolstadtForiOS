import SwiftUI

struct ArtistDetailIntroContent<Note: View>: View {
    let summary: String?
    let topPadding: CGFloat
    @ViewBuilder let note: () -> Note
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    introText

                    note()
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    introText
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)

                    note()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, topPadding)
    }

    @ViewBuilder
    private var introText: some View {
        if let summary {
            Text(summary)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

}
