import ImageIO
import Nuke
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Rudolstadt

@MainActor
struct RemoteImageRequestTests {
    @Test
    func displaySizesShareCacheEntriesWithinABucket() throws {
        let url = URL(fileURLWithPath: "/artist.jpg")
        let card = try #require(displayImageRequest(for: url, size: CGSize(width: 156, height: 156), scale: 3))
        let narrowerCard = try #require(displayImageRequest(for: url, size: CGSize(width: 150, height: 150), scale: 3))
        let detail = try #require(displayImageRequest(for: url, size: CGSize(width: 390, height: 390), scale: 3))
        let cache = ImagePipeline.shared.cache

        #expect(cache.makeImageCacheKey(for: card) == cache.makeImageCacheKey(for: narrowerCard))
        #expect(cache.makeImageCacheKey(for: card) != cache.makeImageCacheKey(for: detail))
        #expect(cache.makeImageCacheKey(for: card) != cache.makeImageCacheKey(for: ImageRequest(url: url)))
        #expect(displayImageRequest(for: url, size: .zero, scale: 3) == nil)
    }

    @Test
    func downsamplingPreservesTheOrientationOfAJPEG() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let source = UIGraphicsImageRenderer(size: CGSize(width: 1200, height: 800), format: format).image {
            UIColor.red.setFill()
            $0.fill(CGRect(x: 0, y: 0, width: 1200, height: 800))
        }
        let pixels = try #require(source.cgImage)
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, pixels, [kCGImagePropertyOrientation: CGImagePropertyOrientation.right.rawValue] as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))

        let url = try #require(URL(string: "data:image/jpeg;base64,\(data.base64EncodedString())"))
        let request = try #require(displayImageRequest(for: url, size: CGSize(width: 156, height: 128), scale: 3))
        let pipeline = ImagePipeline { $0.imageCache = ImageCache() }
        let image = try await pipeline.image(for: request)
        let bitmap = try #require(image.cgImage)

        #expect(image.imageOrientation == .right)
        #expect(bitmap.width == 768)
        #expect(bitmap.height == 512)
        #expect(pipeline.cache[request] != nil)
        #expect(pipeline.cache[ImageRequest(url: url)] == nil)
    }
}
