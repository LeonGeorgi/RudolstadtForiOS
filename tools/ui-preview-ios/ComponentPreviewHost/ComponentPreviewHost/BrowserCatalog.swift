import Foundation

struct BrowserExample: Identifiable {
    let id: String
    let pages: [ComponentGalleryPage]

    var title: String {
        var parts = pages[0].title.components(separatedBy: " · ")
        if let last = parts.last, ["light", "dark"].contains(last) { parts.removeLast() }
        if parts.count > 1, ["Artist details", "Artist overview", "Stage details", "Recommendations section", "Day selector"].contains(parts[0]) {
            parts.removeFirst()
        }
        return parts.joined(separator: " · ")
    }

    func matches(_ query: String) -> Bool {
        query.isEmpty || pages.contains {
            $0.name.localizedCaseInsensitiveContains(query) || $0.title.localizedCaseInsensitiveContains(query)
        }
    }

    func page(dark: Bool) -> ComponentGalleryPage {
        pages.first(where: { $0.name.hasSuffix(dark ? "-dark" : "-light") }) ?? pages[0]
    }

    static func identifier(for page: ComponentGalleryPage) -> String {
        for suffix in ["-light", "-dark"] where page.name.hasSuffix(suffix) {
            return String(page.name.dropLast(suffix.count))
        }
        return page.name
    }
}

struct BrowserCategory: Identifiable {
    let id: String
    let title: String
    let icon: String
    let section: String
    let examples: [BrowserExample]

    func matchingExamples(_ query: String) -> [BrowserExample] {
        title.localizedCaseInsensitiveContains(query) ? examples : examples.filter { $0.matches(query) }
    }
}

@MainActor
enum BrowserCatalog {
    static let categories: [BrowserCategory] = {
        let definitions: [(String, String, String, String, [String])] = [
            ("stage", "Stage details", "mappin.and.ellipse", "Screens", ["stage-detail"]),
            ("artist-overview", "Artist overview", "person.3", "Screens", ["artist-overview"]),
            ("artist", "Artist details", "person.crop.rectangle", "Screens", ["artist-detail"]),
            ("friends", "Recommendations", "person.2", "Screens", ["friends-recommendations"]),
            ("friends-together", "Going together", "person.2.fill", "Screens", ["friends-together"]),
            ("program-schedule", "Schedule", "calendar", "Screens", ["program-schedule"]),
            ("program-timeline", "Programme timeline", "calendar.day.timeline.left", "Screens", ["program-timeline"]),
            ("personal-plan", "My Plan", "calendar.badge.checkmark", "Screens", ["personal-plan"]),
            ("locations", "Locations", "map", "Screens", ["locations"]),
            ("news-screens", "News", "megaphone", "Screens", ["news-list", "news-article"]),
            ("schedule", "Schedule tiles", "calendar", "Components", ["schedule"]),
            ("plan", "Personal plan", "point.topleft.down.to.point.bottomright.curvepath", "Components", ["plan"]),
            ("recommendations", "Recommendation cards", "sparkles", "Components", ["recommendations"]),
            ("ratings", "Ratings", "heart", "Components", ["ratings"]),
            ("profiles", "Friends & profiles", "person.crop.circle", "Components", ["profiles"]),
            ("lists", "Lists & badges", "list.bullet", "Components", ["lists", "badges"]),
            ("images", "Artists & images", "photo", "Components", ["artists", "images"]),
            ("details", "Detail elements", "text.alignleft", "Components", ["details"]),
            ("media", "Audio & video", "play.rectangle", "Components", ["media"]),
            ("tabs", "Day selector", "rectangle.split.3x1", "Components", ["tabs"]),
            ("status", "News & status", "info.circle", "Components", ["news", "states", "sections"]),
            ("controls", "Saved controls", "bookmark", "Components", ["controls"]),
            ("event-context", "Concert context preview", "ellipsis.rectangle", "Components", ["event-context"]),
        ]
        var remaining = PreviewCatalog.pages
        var categories: [BrowserCategory] = []
        for (id, title, icon, section, prefixes) in definitions {
            let pages = remaining.filter { page in prefixes.contains { page.matches($0) } }
            remaining.removeAll { page in prefixes.contains { page.matches($0) } }
            if !pages.isEmpty {
                categories.append(category(id, title, icon, section, pages))
            }
        }
        // New gallery prefixes stay discoverable before a dedicated category is added.
        if !remaining.isEmpty {
            categories.append(category("other", "Other components", "square.grid.2x2", "Components", remaining))
        }
        return categories
    }()

    private static func category(_ id: String, _ title: String, _ icon: String, _ section: String,
                                 _ pages: [ComponentGalleryPage]) -> BrowserCategory {
        var examples: [BrowserExample] = []
        for page in pages {
            let id = BrowserExample.identifier(for: page)
            if !examples.contains(where: { $0.id == id }) {
                examples.append(BrowserExample(id: id, pages: pages.filter { BrowserExample.identifier(for: $0) == id }))
            }
        }
        return BrowserCategory(id: id, title: title, icon: icon, section: section, examples: examples)
    }
}
