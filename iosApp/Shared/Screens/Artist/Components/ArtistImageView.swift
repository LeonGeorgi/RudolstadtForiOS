import Nuke
import NukeUI
import SwiftUI

enum ArtistImageLoadingStyle {
    case standard
    case quiet
}

struct ArtistImageView: View {
    let artist: Artist
    let fullImage: Bool
    let loadingStyle: ArtistImageLoadingStyle
    let decodingSize: CGSize?
    let onImageLoaded: ((PlatformImage) -> Void)?

    init(
        artist: Artist,
        fullImage: Bool,
        loadingStyle: ArtistImageLoadingStyle = .standard,
        decodingSize: CGSize? = nil,
        onImageLoaded: ((PlatformImage) -> Void)? = nil
    ) {
        self.artist = artist
        self.fullImage = fullImage
        self.loadingStyle = loadingStyle
        self.decodingSize = decodingSize
        self.onImageLoaded = onImageLoaded
    }

    private var selectedImageURL: URL? {
        if fullImage, let fullImageUrl = artist.fullImageUrl {
            return fullImageUrl
        }
        return artist.thumbImageUrl
    }

    private var placeholderImage: some View {
        Image(fullImage ? "placeholder" : "placeholder_thumb")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .clipped()
    }

    var body: some View {
        RemoteImageView(url: selectedImageURL, loadingStyle: loadingStyle,
                        decodingSize: decodingSize,
                        identifier: { "artist-image-\($0)-\(artist.id)" },
                        onImageLoaded: onImageLoaded) {
            placeholderImage
        }
    }
}

func displayImageRequest(for url: URL, size: CGSize, scale: CGFloat) -> ImageRequest? {
    let width = size.width * scale
    let height = size.height * scale
    guard width.isFinite, height.isFinite, width > 0, height > 0 else { return nil }

    // Share variants across small layout changes while keeping enough pixels for aspect fill.
    let step: CGFloat = 64
    let pixels = CGSize(width: ceil(width / step) * step, height: ceil(height / step) * step)
    var options = ImageRequest.ThumbnailOptions(size: pixels, unit: .pixels, contentMode: .aspectFill)
    #if os(iOS)
    // Nuke 12.9 applies the source orientation when wrapping the thumbnail in a UIImage.
    options.createThumbnailWithTransform = false
    #else
    options.createThumbnailWithTransform = true
    #endif
    return ImageRequest(url: url, userInfo: [.thumbnailKey: options])
}

@MainActor
func cachedRemoteImage(for url: URL, pipeline: ImagePipeline = .shared) -> PlatformImage? {
    cachedRemoteImage(for: ImageRequest(url: url), pipeline: pipeline)
}

@MainActor
private func cachedRemoteImage(for request: ImageRequest, pipeline: ImagePipeline = .shared) -> PlatformImage? {
    guard let cached = pipeline.cache[request], !cached.isPreview else { return nil }
    return cached.image
}

struct RemoteImageView<Placeholder: View>: View {
    let url: URL?
    let loadingStyle: ArtistImageLoadingStyle
    let decodingSize: CGSize?
    let identifier: (String) -> String
    let onImageLoaded: ((PlatformImage) -> Void)?
    let placeholder: () -> Placeholder

    @Environment(\.displayScale) private var displayScale

    init(url: URL?, loadingStyle: ArtistImageLoadingStyle = .standard,
         decodingSize: CGSize? = nil,
         identifier: @escaping (String) -> String = { "remote-image-\($0)" },
         onImageLoaded: ((PlatformImage) -> Void)? = nil,
         @ViewBuilder placeholder: @escaping () -> Placeholder) {
        self.url = url
        self.loadingStyle = loadingStyle
        self.decodingSize = decodingSize
        self.identifier = identifier
        self.onImageLoaded = onImageLoaded
        self.placeholder = placeholder
    }

    private func loaded(_ image: Image) -> some View {
        image.resizable().aspectRatio(contentMode: .fill).clipped()
            .accessibilityIdentifier(identifier("loaded"))
    }

    @ViewBuilder private func cached(_ image: PlatformImage) -> some View {
        #if os(iOS)
        loaded(Image(uiImage: image))
        #else
        loaded(Image(nsImage: image))
        #endif
    }

    var body: some View {
        if let url {
            GeometryReader { geometry in
                if let request = displayImageRequest(
                    for: url, size: decodingSize ?? geometry.size, scale: displayScale
                ) {
                    image(for: request)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    skeleton
                }
            }
        } else {
            placeholder().accessibilityIdentifier(identifier("placeholder"))
        }
    }

    private var skeleton: some View {
        RemoteImageLoadingSkeleton(loadingStyle: loadingStyle)
            .accessibilityIdentifier(identifier("loading"))
    }

    @ViewBuilder
    private func image(for request: ImageRequest) -> some View {
        if let image = cachedRemoteImage(for: request) {
            cached(image)
                .task(id: ObjectIdentifier(image)) { onImageLoaded?(image) }
        } else {
            LazyImage(request: request) { state in
                if let image = state.image {
                    loaded(image)
                } else if state.error != nil {
                    placeholder().accessibilityIdentifier(identifier("failed"))
                } else {
                    skeleton
                }
            }
            .priority(.high)
            .onCompletion { result in
                if case .success(let response) = result {
                    onImageLoaded?(response.image)
                }
            }
            // LazyImage compares requests without their thumbnail options.
            .id(ImagePipeline.shared.cache.makeImageCacheKey(for: request))
            .transaction { $0.animation = nil }
        }
    }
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

struct ArtistImageView_Previews: PreviewProvider {
    static var previews: some View {
        ArtistImageView(artist: .example, fullImage: false)
    }
}
