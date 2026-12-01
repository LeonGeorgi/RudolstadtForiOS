import SwiftUI

struct ArtistPlaceholderImage: View {
    var fullImage = false

    var body: some View {
        Image(fullImage ? "placeholder" : "placeholder_thumb")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .clipped()
    }
}

enum ArtistImageLoadingStyle {
    case standard
    case quiet
}

struct RemoteImageLoadingSkeleton: View {
    var loadingStyle: ArtistImageLoadingStyle = .standard
    @Environment(\.colorScheme) private var colorScheme
    @State private var skeletonShimmerPhase: CGFloat = -1

    private var skeletonBaseColor: Color {
        colorScheme == .dark ? .white.opacity(0.10) : .black.opacity(0.08)
    }

    private var skeletonHighlightColor: Color {
        colorScheme == .dark ? .white.opacity(0.18) : .white.opacity(0.45)
    }

    @ViewBuilder var body: some View {
        if loadingStyle == .quiet {
            Rectangle()
                .fill(skeletonBaseColor)
        } else {
            Rectangle()
                .fill(skeletonBaseColor)
                .overlay {
                    GeometryReader { proxy in
                        let width = max(proxy.size.width, 1)

                        LinearGradient(
                            colors: [.clear, skeletonHighlightColor, .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: width * 0.6)
                        .blur(radius: 10)
                        .offset(x: skeletonShimmerPhase * width * 1.8)
                    }
                    .clipped()
                }
                .overlay {
                    ProgressView()
                        .tint(colorScheme == .dark ? .white.opacity(0.9) : .secondary)
                        .padding(10)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .onAppear {
                    guard skeletonShimmerPhase == -1 else {
                        return
                    }

                    withAnimation(
                        .linear(duration: 1.15).repeatForever(autoreverses: false)
                    ) {
                        skeletonShimmerPhase = 1
                    }
                }
        }
    }
}

