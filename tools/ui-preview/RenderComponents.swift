import AppKit
import CoreText
import SwiftUI

@main
struct RenderComponents {
    @MainActor
    static func main() throws {
        let started = Date()
        let arguments = CommandLine.arguments
        guard arguments.count == 4, let scale = Double(arguments[3]), scale.isFinite, scale > 0 else {
            throw CocoaError(.validationMissingMandatoryProperty)
        }
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        for font in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        let output = URL(fileURLWithPath: arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let selection = arguments[2]
        let pages = ComponentGallery.pages.filter { $0.matches(selection) }
        guard !pages.isEmpty else { throw CocoaError(.fileNoSuchFile) }
        var images: [[String: Any]] = []
        for page in pages {
            let pageStarted = Date()
            let png: Data
            if page.usesHostingView {
                png = try hostingSnapshot(page: page, scale: scale)
            } else {
                let renderer = ImageRenderer(content: page.content)
                renderer.scale = scale
                renderer.proposedSize = ProposedViewSize(width: page.size.width, height: page.size.height)
                renderer.isOpaque = true
                guard let image = renderer.cgImage,
                      let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                png = data
            }
            let filename = page.name + ".png"
            try png.write(to: output.appendingPathComponent(filename), options: .atomic)
            images.append([
                "name": page.name, "title": page.title, "file": filename,
                "width": page.size.width, "height": page.size.height,
                "renderSeconds": Date().timeIntervalSince(pageStarted),
                "renderer": page.usesHostingView ? "NSHostingView" : "ImageRenderer",
            ])
        }
        let result: [String: Any] = ["renderSeconds": Date().timeIntervalSince(started), "images": images]
        let json = try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys])
        print(String(decoding: json, as: UTF8.self))
    }

    /// Realizes lazy ScrollView content in an offscreen native host. No app data or navigation is involved.
    @MainActor
    private static func hostingSnapshot(page: ComponentGalleryPage, scale: CGFloat) throws -> Data {
        let bounds = CGRect(origin: .zero, size: page.size)
        let host = NSHostingView(rootView: page.content)
        host.frame = bounds
        let window = NSWindow(contentRect: bounds, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: page.name.hasSuffix("-dark") ? .darkAqua : .aqua)
        window.hasShadow = false
        window.setFrameOrigin(NSPoint(x: -10000, y: -10000))
        window.contentView = host
        window.orderFrontRegardless()
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.08))
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil,
            pixelsWide: Int(ceil(page.size.width * scale)), pixelsHigh: Int(ceil(page.size.height * scale)),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else {
            throw CocoaError(.fileWriteUnknown)
        }
        bitmap.size = page.size
        host.cacheDisplay(in: bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return png
    }

}
