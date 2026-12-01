import SwiftUI

struct ArtistDetailInlineHeader<ImageContent: View, Tags: View, Rating: View>: View {
    let title: String
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let image: () -> ImageContent
    @ViewBuilder let tags: () -> Tags
    @ViewBuilder let rating: () -> Rating

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: 16) {
                image()

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(
                        alignment: dynamicTypeSize.isAccessibilitySize
                            ? .leading
                            : .center,
                        spacing: 8
                    ) {
                        tags()

                        Text(title)
                            .font(
                                dynamicTypeSize.isAccessibilitySize
                                    ? .title2.bold()
                                    : .title.bold()
                            )
                            .multilineTextAlignment(
                                dynamicTypeSize.isAccessibilitySize
                                    ? .leading
                                    : .center
                            )
                            .lineLimit(
                                dynamicTypeSize.isAccessibilitySize ? nil : 3
                            )
                            .accessibilityHeading(.h1)
                            .modifier(ArtistDetailTitleVisibility(onChange: onTitleVisibilityChange))
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: dynamicTypeSize.isAccessibilitySize
                            ? .leading
                            : .center
                    )
                    .layoutPriority(1)

                    rating()
                }
                .padding(.top, 4)
            }
        }
    }
}

struct ArtistDetailProfileContent<ImageContent: View, Tags: View, Rating: View>: View {
    let title: String
    @ViewBuilder let image: () -> ImageContent
    @ViewBuilder let tags: () -> Tags
    @ViewBuilder let rating: () -> Rating

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            image()
                .frame(minHeight: 96, idealHeight: 96, maxHeight: 240)
                .frame(maxWidth: .infinity)
                .layoutPriority(-1)

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityHeading(.h1)

                    tags()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)

                rating()
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
    }
}

struct ArtistDetailHero<ImageContent: View, Tags: View, Rating: View>: View {
    let title: String
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let image: () -> ImageContent
    @ViewBuilder let tags: () -> Tags
    @ViewBuilder let rating: () -> Rating

    var body: some View {
        GeometryReader { proxy in
            let scrollOffset = offset(in: proxy)
            image()
                .overlay { DetailHeroScrim() }
                .overlay(alignment: .bottomLeading) {
                    HStack(alignment: .bottom, spacing: 12) {
                        DetailHeroHeader(title: title, onTitleVisibilityChange: onTitleVisibilityChange) {
                            tags()
                        }
                        .layoutPriority(1)
                        rating()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                    .modifier(
                        DetailHeroIdentityFade(scrollOffset: scrollOffset, heroHeight: proxy.size.height))
                }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func offset(in proxy: GeometryProxy) -> CGFloat {
        if #available(iOS 17.0, macOS 14.0, *) {
            return max(-proxy.frame(in: .scrollView(axis: .vertical)).minY, 0)
        }
        return 0
    }
}

private struct ArtistDetailTitleVisibility: ViewModifier {
    let onChange: (Bool) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.onScrollVisibilityChange(threshold: 0.1, onChange)
        } else {
            content
        }
    }
}
