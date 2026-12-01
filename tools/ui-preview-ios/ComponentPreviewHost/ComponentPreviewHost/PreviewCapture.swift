import SwiftUI
import UIKit

struct PreviewCaptureHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> PreviewCaptureController { PreviewCaptureController() }
    func updateUIViewController(_ controller: PreviewCaptureController, context: Context) {}
}

@MainActor
final class PreviewCaptureController: UIViewController {
    private var captureTask: Task<Void, Never>?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard captureTask == nil else { return }
        captureTask = Task { await capture() }
    }

    private func capture() async {
        let started = ProcessInfo.processInfo.systemUptime
        let arguments = ProcessInfo.processInfo.arguments
        func argument(_ name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        do {
            var selections: [String] = []
            for index in arguments.indices where arguments[index] == "--only" {
                guard arguments.indices.contains(index + 1),
                      !arguments[index + 1].isEmpty, !arguments[index + 1].hasPrefix("--") else {
                    throw CaptureError.missingSelection
                }
                selections.append(arguments[index + 1])
            }
            if selections.isEmpty { selections = ["all"] }
            let scale = Double(argument("--scale") ?? "2") ?? .nan
            guard scale.isFinite, scale > 0, scale <= 4 else { throw CaptureError.invalidScale }
            let pages = try selectedPages(selections)
            var images: [[String: Any]] = []
            for page in pages {
                try Task.checkCancellation()
                let pageStarted = ProcessInfo.processInfo.systemUptime
                let host = UIHostingController(rootView: PhonePreviewPage(page: page).tint(.rudolstadt).transaction { transaction in
                    transaction.animation = nil
                    transaction.disablesAnimations = true
                })
                let dark = page.name.hasSuffix("-dark")
                host.overrideUserInterfaceStyle = dark ? .dark : .light
                host.traitOverrides.displayScale = scale
                host.view.contentScaleFactor = scale
                addChild(host)
                view.addSubview(host.view)
                host.view.frame = CGRect(origin: .zero, size: page.size)
                host.view.backgroundColor = dark ? .black : .white
                host.didMove(toParent: self)
                host.view.setNeedsLayout()
                host.view.layoutIfNeeded()
                // Realize lazy and UIKit-backed content before the native snapshot.
                try await Task.sleep(for: .milliseconds(page.name == "host-browser" ? 1200 : 300))
                host.view.layoutIfNeeded()
                let png = try snapshot(host.view, scale: scale)
                let metadata: [String: Any] = [
                    "name": page.name, "title": page.title, "file": page.name + ".png",
                    "width": page.size.width, "height": page.size.height,
                    "renderSeconds": ProcessInfo.processInfo.systemUptime - pageStarted,
                    "renderer": "UIHostingController",
                ]
                var image = metadata
                image["pngBase64"] = png.base64EncodedString()
                try emit("PREVIEW_IMAGE", image)
                images.append(metadata)
                host.willMove(toParent: nil)
                host.view.removeFromSuperview()
                host.removeFromParent()
            }
            #if targetEnvironment(macCatalyst)
            let catalystBuild = true
            #else
            let catalystBuild = false
            #endif
            try emit("PREVIEW_OUTPUT", [
                "isIOSAppOnMac": ProcessInfo.processInfo.isiOSAppOnMac,
                "compiledForMacCatalyst": catalystBuild,
                "isMacCatalystApp": ProcessInfo.processInfo.isMacCatalystApp,
                "systemVersion": UIDevice.current.systemVersion,
                "userInterfaceIdiom": UIDevice.current.userInterfaceIdiom.rawValue,
                "renderSeconds": ProcessInfo.processInfo.systemUptime - started,
                "scale": scale, "selection": selections.joined(separator: ","),
                "selections": selections, "images": images,
            ])
            exit(0)
        } catch {
            print("PREVIEW_ERROR: \(error)")
            exit(1)
        }
    }

    private func selectedPages(_ selections: [String]) throws -> [ComponentGalleryPage] {
        if let browser = selections.first(where: { $0 == "host" || $0.hasPrefix("host-") }) {
            guard selections.count == 1 else { throw CaptureError.browserMustBeSelectedAlone }
            let filter = browser == "host" ? "all" : String(browser.dropFirst("host-".count))
            guard PreviewCatalog.pages.contains(where: { $0.matches(filter) }) else {
                throw CaptureError.unknownSelection(browser)
            }
            return [ComponentGalleryPage(
                name: "host-browser", title: "Component library · iOS host",
                size: CGSize(width: 1480, height: 900),
                content: AnyView(ComponentBrowser(filter: filter)))]
        }

        var seen = Set<String>()
        var pages: [ComponentGalleryPage] = []
        for selection in selections {
            let matches = PreviewCatalog.pages.filter { $0.matches(selection) }
            guard !matches.isEmpty else { throw CaptureError.unknownSelection(selection) }
            pages.append(contentsOf: matches.filter { seen.insert($0.name).inserted })
        }
        return pages
    }

    private func snapshot(_ view: UIView, scale: CGFloat) throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: view.bounds.size, format: format).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        guard let png = image.pngData() else { throw CaptureError.invalidImage }
        return png
    }

    private func emit(_ prefix: String, _ value: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        print(prefix + ": " + String(decoding: data, as: UTF8.self))
    }
}

private enum CaptureError: Error {
    case invalidScale
    case invalidImage
    case missingSelection
    case unknownSelection(String)
    case browserMustBeSelectedAlone
}
