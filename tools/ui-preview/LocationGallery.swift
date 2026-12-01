import SwiftUI

@MainActor
enum LocationGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let variants: [(name: String, title: String, query: String, showsPlan: Bool, largeText: Bool)] = [
            ("standard", "Grouped places · festival site plan", "", true, false),
            ("search", "Search · matching places", "Heinepark", true, false),
            ("no-matches", "Search · no matching places", "Unbekannter Ort", false, false),
            ("accessibility", "Accessibility · long name and note", "", false, true),
        ]
        return variants.map { variant in
            let content = LocationGalleryScreen(showsPlan: variant.showsPlan, query: variant.query)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, variant.largeText ? .accessibility2 : .large)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(
                name: "locations-\(variant.name)-\(mode)", title: "Locations · \(variant.title) · \(mode)",
                size: CGSize(width: 390, height: variant.largeText ? 960 : 844),
                content: AnyView(content), usesHostingView: true)
        }
    }
}

private struct LocationGalleryScreen: View {
    private struct Place: Identifiable {
        let id: Int
        let title: String
        var note: String? = nil
        var code: String? = nil
        var systemImage = "mappin"
        let color: Color
    }

    private static let sections: [LocationListSection<Place>] = [
        .init(id: "town", title: "Altstadt", entries: [
            .init(id: 1, title: "Große Bühne Markt", code: "1", color: .stageType1),
            .init(id: 2, title: "Theater im Stadthaus", code: "2", color: .stageType1),
            .init(id: 3, title: "Tourist-Information", note: "Informationen und Treffpunkt am Marktplatz", systemImage: "info.circle", color: .stageType3),
        ]),
        .init(id: "park", title: "Heinepark", entries: [
            .init(id: 4, title: "Konzertbühne im Heinepark am Eingang zur Festwiese", code: "12", color: .stageType2),
            .init(id: 5, title: "Fahrradstellplatz", note: "Über den südlichen Eingang des Heineparks erreichbar", systemImage: "bicycle", color: .stageType3),
        ]),
    ]
    private static let ungrouped = [
        Place(id: 6, title: "Shuttle-Haltestelle", systemImage: "bus", color: .stageType3),
    ]

    let showsPlan: Bool
    @State private var searchText: String
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    init(showsPlan: Bool, query: String) {
        self.showsPlan = showsPlan
        _searchText = State(initialValue: query)
    }

    var body: some View {
        let screen = LocationListContent(
            sections: visibleSections, ungrouped: matches(in: Self.ungrouped),
            sitePlanLink: showsPlan ? planLink : nil, searchText: $searchText
        ) { place in
            NavigationLink(value: place.id) {
                LocationListRowContent(title: place.title, note: place.note) {
                    StageNumberBadge(code: place.code, systemImage: place.systemImage,
                                     backgroundColor: place.color, size: 34)
                }
            }
            .allowsHitTesting(showsNavigation)
        }
        if showsNavigation {
            NavigationStack {
                screen.navigationDestination(for: Int.self) { id in
                    let allPlaces = Self.sections.flatMap(\.entries) + Self.ungrouped
                    previewDestination(title: allPlaces.first { $0.id == id }?.title ?? "Ort")
                }
            }
        } else {
            screen.list
        }
    }

    private var visibleSections: [LocationListSection<Place>] {
        Self.sections.compactMap { section in
            let entries = matches(in: section.entries)
            guard !entries.isEmpty else { return nil }
            return LocationListSection(id: section.id, title: section.title, entries: entries)
        }
    }

    private func matches(in places: [Place]) -> [Place] {
        guard !searchText.isEmpty else { return places }
        return places.filter { place in
            [place.title, place.note, place.code].compactMap { $0 }
                .contains { $0.localizedStandardContains(searchText) }
        }
    }

    private var planLink: some View {
        NavigationLink {
            previewDestination(title: "Offizieller Lageplan")
        } label: {
            LocationSitePlanLabel(title: "Offizieller Lageplan")
        }
        .allowsHitTesting(showsNavigation)
    }

    private func previewDestination(title: String) -> some View {
        Text("Lokales Vorschauziel")
            .foregroundStyle(.secondary)
            .navigationTitle(title)
    }
}
