import SwiftUI

#if DEBUG
struct ArtistDescriptionBlock_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        ArtistDescriptionBlock(
            description: PreviewMockData.featuredArtist.formattedDescription
        )
        .previewMockEnvironment(suiteName: "ArtistDescriptionBlockPreview")
        .previewLayout(.sizeThatFits)
    }
}
#endif
