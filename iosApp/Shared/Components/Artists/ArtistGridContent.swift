import SwiftUI

struct ArtistArtwork<ImageContent: View, Rating: View, Friends: View>: View {
    private let image: ImageContent
    private let rating: Rating
    private let friends: Friends

    init(@ViewBuilder image: () -> ImageContent,
         @ViewBuilder rating: () -> Rating,
         @ViewBuilder friends: () -> Friends) {
        self.image = image()
        self.rating = rating()
        self.friends = friends()
    }

    var body: some View {
        Color.secondary.opacity(0.08)
            .aspectRatio(8.0 / 7.0, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    image.frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
            .overlay(alignment: .bottomTrailing) { rating.padding(8) }
            .overlay(alignment: .topTrailing) { friends }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct ArtistGridCaption: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)

            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .topLeading
        )
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.top, 7)
    }
}
