import CoreText
import SwiftUI
import UIKit

@main
struct ComponentPreviewHostApp: App {
    init() {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if ProcessInfo.processInfo.arguments.contains("--capture") {
                    PreviewCaptureHost()
                } else if ProcessInfo.processInfo.arguments.contains("--phone-preview") {
                    PhonePreview()
                } else {
                    ComponentBrowser()
                }
            }
            .tint(.rudolstadt)
        }
    }
}

/// Render the selected screen at the root so the library's navigation never supplies its toolbar.
private struct PhonePreview: View {
    private var page: ComponentGalleryPage? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "--only"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return PreviewCatalog.pages.first { $0.matches(arguments[index + 1]) }
    }

    var body: some View {
        if let page {
            PhonePreviewPage(page: page)
                .preferredColorScheme(page.name.hasSuffix("-dark") ? .dark : .light)
        } else {
            ContentUnavailableView("No matching example", systemImage: "magnifyingglass")
        }
    }
}

/// Give SwiftUI the same native tab context that determines search placement in the app.
struct PhonePreviewPage: View {
    let page: ComponentGalleryPage
    @State private var selectedTab = "artists"

    var body: some View {
        if UIDevice.current.userInterfaceIdiom == .phone && page.name.hasPrefix("artist-overview-") {
            TabView(selection: $selectedTab) {
                Tab("locations.title", systemImage: "map.fill", value: "locations") { unavailable }
                Tab("schedule.title", systemImage: "calendar", value: "schedule") { unavailable }
                Tab("artists.title", systemImage: "theatermasks.fill", value: "artists") { page.content }
                Tab("more.friends.title", systemImage: "person.2.fill", value: "friends") { unavailable }
                Tab("more.title", systemImage: "ellipsis", value: "more") { unavailable }
            }
        } else {
            page.content
        }
    }

    private var unavailable: some View {
        ContentUnavailableView("Preview unavailable", systemImage: "rectangle.on.rectangle")
    }
}

@MainActor
enum PreviewCatalog {
    static let pages = ComponentGallery.pages
}
