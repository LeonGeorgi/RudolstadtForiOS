import SwiftUI

/// Local examples use the app's actual page, headers, controls and rows. Map content is schematic.
@MainActor
enum StageDetailGallery {
    struct Fixture {
        var title = "Große Bühne Markt"
        var description: String? = "Mitten in der Altstadt liegt die große Bühne auf dem Marktplatz. Der Zugang ist über die umliegenden Straßen möglich."
        var hasLocation = true
        var showsMap = true
        var hero = true
        var approximate = false
        var sheet = false
        var expanded = false
        var singleDay = false
        var eventCount = 4
        var showsNearby = true
        var mapState = StageMapPreviewState.ready
    }

    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let cases: [(String, String, CGFloat, CGFloat)] = [
            ("portrait", "Portrait · map header", 390, 1060),
            ("compact", "Narrow · long names", 320, 1100),
            ("wide", "Wide · inset map", 820, 1180),
            ("landscape", "Landscape · limited height", 844, 390),
            ("no-location", "No location", 390, 760),
            ("no-map", "Map hidden", 390, 780),
            ("no-events", "No concerts", 390, 800),
            ("single-day", "Single program day", 390, 1060),
            ("approximate", "Approximate location · information", 390, 1120),
            ("map-unavailable", "Map preview unavailable", 390, 1060),
            ("sheet-collapsed", "Map sheet · collapsed information", 390, 620),
            ("sheet-expanded", "Map sheet · expanded information", 390, 790),
            ("sheet-information", "Map sheet · location without concerts", 390, 500),
            ("accessibility", "Large text · map sheet", 390, 1160),
            ("many-events", "Many concerts · highlighted and saved", 390, 1120),
        ]
        return cases.map { name, title, width, height in
            var data = Fixture()
            switch name {
            case "compact": data.title = "Konzertbühne im Heinepark mit einem besonders langen Namen"
            case "wide", "landscape": data.hero = false
            case "no-location": data.hasLocation = false; data.hero = false; data.showsNearby = false
            case "no-map": data.showsMap = false; data.hero = false
            case "no-events": data.eventCount = 0
            case "single-day": data.singleDay = true
            case "approximate": data.approximate = true
            case "map-unavailable": data.mapState = .unavailable
            case "sheet-collapsed", "sheet-expanded", "sheet-information", "accessibility":
                data.sheet = true; data.showsMap = false; data.hero = false; data.showsNearby = false
                data.expanded = name == "sheet-expanded" || name == "accessibility"
                data.approximate = name == "sheet-information" || name == "accessibility"
                if name == "sheet-information" { data.eventCount = 0 }
            case "many-events": data.showsMap = false; data.hero = false; data.eventCount = 12
            default: break
            }
            let content = StageGalleryContent(data: data, accessibility: name == "accessibility", dark: dark)
                .frame(width: width, height: height)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, name == "accessibility" ? .accessibility2 : .large)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "stage-detail-\(name)-\(mode)",
                title: "Stage details · \(title) · \(mode)", size: CGSize(width: width, height: height),
                content: AnyView(content), usesHostingView: true)
        }
    }
}

@MainActor
private struct StageGalleryContent: View {
    let data: StageDetailGallery.Fixture
    let accessibility: Bool
    let dark: Bool
    @State private var selectedDay = "fr"

    private var compactHeader: Bool { data.sheet && !accessibility }
    private var screenData: StageDetailScreenData {
        StageDetailScreenData(title: data.title,
            badge: .init(code: "3", color: .stageType1),
            tags: [.init(id: "area", title: "Altstadt", systemImage: "map"),
                   .init(id: "ticket", title: "Festivalticket", systemImage: "ticket")],
            description: data.description,
            links: [.init(id: "info", title: "Weitere Informationen", destination: URL(fileURLWithPath: "/preview/location"))],
            hasLocation: data.hasLocation, locationIsApproximate: data.approximate)
    }
    private var days: [StageDetailDay] {
        data.singleDay ? [.init(id: "fr", label: "Freitag, 3. Juli")] : [
            .init(id: "do", label: "Do"), .init(id: "fr", label: "Fr"),
            .init(id: "sa", label: "Sa"), .init(id: "so", label: "So")]
    }
    private var events: [PreviewStageEvent] {
        (0..<data.eventCount).map { index in
            PreviewStageEvent(id: index,
                artistName: ["Marla Moya", "La Vespa Cougourdon Ourchestra", "Makatumbe", "Duo Ruut"][index % 4],
                time: ["17:00", "18:30", "20:00", "21:30"][index % 4],
                tag: index == 1 ? "WORKSHOP" : nil, isHighlighted: index == 1)
        }
    }
    private var nearby: [PreviewNearbyStage] {
        guard data.showsNearby else { return [] }
        return (0..<3).map { index in
            PreviewNearbyStage(id: String(index + 4),
                title: ["Neumarkt", "Theater im Stadthaus", "Konzertbühne Heinepark"][index],
                walkTimeAndDistance: ["3 Min. · 180 m", "6 Min. · 420 m", "12 Min. · 850 m"][index],
                badge: .init(code: String(index + 4), color: .stageType2))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if compactHeader {
                StageDetailCompactTitle(title: screenData.title, metadata: screenData.metadata) {
                    screenData.badge.view(size: 28)
                }.padding(12)
                Divider()
            }
            StageDetailScreenContent(data: screenData, labels: .init(
                unknownLocation: Text("Standort unbekannt"), approximateLocation: Text("Ungefährer Standort"),
                approximateInformation: Text("Die Koordinaten sind ungefähr."), locationInformation: Text("Ortsinformationen"),
                map: Text("Karte"), nearby: Text("Bühnen in der Nähe"), date: Text("Datum")),
                showsMap: data.showsMap, usesEdgeToEdgeHero: data.hero, isPresentedInMapSheet: data.sheet,
                attributionInset: 22, initiallyExpandedInformation: data.expanded,
                hasEvents: data.eventCount > 0, days: days, selectedDay: $selectedDay, events: events, nearby: nearby,
                onTitleVisibilityChange: { _ in }, onOpenMap: {}) { _ in
                    StageMapPreviewSurface(state: data.mapState) { schematicMap }
                } eventLink: { event in
                    Button(action: {}) {
                        StageDetailEventRow(isHighlighted: event.isHighlighted) {
                            StageEventRowContent(artistName: event.artistName, time: event.time, tag: event.tag) {
                                ArtistPlaceholderImage().frame(width: 56, height: 49)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } accessories: {
                                if event.id == 1 {
                                    CompactRatingGlyph(rating: 2, iconName: "heart.fill", color: .red, size: 13, spread: 4)
                                        .frame(width: 21, height: 21)
                                }
                                EventSavedControlLabel(isSaved: event.id % 2 == 0)
                            }
                        }
                    }
                } nearbyLink: { place in
                    Button(action: {}) {
                        StageNearbyRow(title: place.title, walkTimeAndDistance: place.walkTimeAndDistance) {
                            place.badge.view(size: 30)
                        }
                    }
                }
        }
        .background(ArtistDetailTheme.fallback(for: dark ? .dark : .light).pageBackground)
        .tint(Color.rudolstadt)
        .environment(\.openURL, OpenURLAction { _ in .handled })
    }

    private var schematicMap: some View {
        ZStack {
            Rectangle().fill(Color.stageType2.opacity(0.12))
            GeometryReader { geometry in
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geometry.size.height * 0.2))
                    path.addLine(to: CGPoint(x: geometry.size.width, y: geometry.size.height * 0.8))
                    path.move(to: CGPoint(x: geometry.size.width * 0.7, y: 0))
                    path.addLine(to: CGPoint(x: geometry.size.width * 0.3, y: geometry.size.height))
                }
                .stroke(Color.primary.opacity(0.12), lineWidth: 14)
            }
            screenData.badge.view(size: 40)
            VStack { Text("Schematic map · Gallery").font(.caption2).foregroundStyle(.secondary); Spacer() }
                .padding(.top, 16)
        }
    }
}

private struct PreviewStageEvent: Identifiable {
    let id: Int
    let artistName: String
    let time: String
    var tag: String?
    var isHighlighted = false
}

private struct PreviewNearbyStage: Identifiable {
    let id: String
    let title: String
    let walkTimeAndDistance: String
    let badge: DetailStageBadgeData
}
