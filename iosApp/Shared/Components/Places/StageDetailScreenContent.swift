import SwiftUI

struct DetailStageBadgeData {
    var code: String?
    var systemImage = "mappin"
    var color: Color

    func view(size: CGFloat) -> StageNumberBadge {
        StageNumberBadge(code: code, systemImage: systemImage, backgroundColor: color, size: size)
    }
}

struct DetailExternalLink: Identifiable {
    let id: String
    let title: String
    let destination: URL
}

struct StageDetailScreenData {
    var title: String
    var badge: DetailStageBadgeData
    var tags: [Tag] = []
    var description: String?
    var links: [DetailExternalLink] = []
    var hasLocation = true
    var locationIsApproximate = false

    struct Tag: Identifiable {
        let id: String
        let title: String
        let systemImage: String
    }

    var hasLocationInfo: Bool { description?.isEmpty == false || !links.isEmpty }
    var metadata: String? {
        let text = tags.map(\.title).filter { !$0.isEmpty }.joined(separator: " · ")
        return text.isEmpty ? nil : text
    }
}

struct StageDetailScreenLabels {
    var unknownLocation = Text("stage.location.unknown")
    var approximateLocation = Text("stage.location.approximate")
    var approximateInformation = Text("site_plan.coordinates_approximate")
    var locationInformation = Text("stage.location_info")
    var map = Text("stage.map")
    var nearby = Text("stage.nearby")
    var date = Text("Date")
}

struct StageDetailScreenEvent: Identifiable {
    let id: Int
    let artistName: String
    let time: String
    var tag: String?
    var isHighlighted = false
}

struct StageDetailScreenNearby: Identifiable {
    let id: String
    let title: String
    let walkTimeAndDistance: String
    let badge: DetailStageBadgeData
    var accessibilityIdentifier: String? = nil
}

struct StageDetailScreenEventLabel<Artwork: View, Accessories: View>: View {
    let event: StageDetailScreenEvent
    let artwork: Artwork
    let accessories: Accessories

    var body: some View {
        StageDetailEventRow(isHighlighted: event.isHighlighted) {
            StageEventRowContent(artistName: event.artistName, time: event.time, tag: event.tag) {
                artwork
            } accessories: { accessories }
            .accessibilityIdentifier("event-\(event.id)")
        }
    }
}

struct StageDetailScreenMap<Preview: View>: View {
    let data: StageDetailScreenData
    let labels: StageDetailScreenLabels
    let usesEdgeToEdgeHero: Bool
    let attributionInset: CGFloat
    let onTitleVisibilityChange: (Bool) -> Void
    let onOpenMap: () -> Void
    @ViewBuilder let preview: (CGFloat) -> Preview

    var body: some View {
        StageDetailMapButton(label: labels.map, action: onOpenMap) {
            StageDetailMap(title: data.title, usesEdgeToEdgeHero: usesEdgeToEdgeHero,
                attributionInset: attributionInset, onTitleVisibilityChange: onTitleVisibilityChange,
                preview: preview) {
                StageDetailScreenTags(tags: data.tags, appearance: .overImage)
            }
        }
        .accessibilityIdentifier("stage-map-preview")
    }
}

private struct StageDetailScreenTags: View {
    let tags: [StageDetailScreenData.Tag]
    let appearance: DetailTag.Appearance

    var body: some View {
        if !tags.isEmpty {
            DetailTags {
                ForEach(tags) { tag in
                    DetailTag(title: tag.title, systemImage: tag.systemImage, appearance: appearance)
                }
            }
        }
    }
}

/// Complete stage composition. Inputs contain display values; navigation and map services are supplied by the caller.
struct StageDetailScreenContent<Map: View, DecoratedMap: View, Artwork: View, Accessories: View,
                                EventLink: View, NearbyLink: View>: View {
    let data: StageDetailScreenData
    var labels = StageDetailScreenLabels()
    var showsMap = true
    var usesEdgeToEdgeHero = false
    var isPresentedInMapSheet = false
    var attributionInset: CGFloat = 0
    var initiallyExpandedInformation = false
    var isTitleVisible = true
    let hasEvents: Bool
    let days: [StageDetailDay]
    @Binding var selectedDay: String
    let events: [StageDetailScreenEvent]
    let nearby: [StageDetailScreenNearby]
    let onTitleVisibilityChange: (Bool) -> Void
    let onOpenMap: () -> Void
    @ViewBuilder let map: (CGFloat) -> Map
    @ViewBuilder let decorateMap: (StageDetailScreenMap<Map>) -> DecoratedMap
    @ViewBuilder let eventArtwork: (Int) -> Artwork
    @ViewBuilder let eventAccessories: (Int) -> Accessories
    @ViewBuilder let eventLink: (Int, StageDetailScreenEventLabel<Artwork, Accessories>) -> EventLink
    @ViewBuilder let nearbyLink: (String, StageNearbyRow<StageNumberBadge>) -> NearbyLink
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var compactHeader: Bool { isPresentedInMapSheet && !dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        StageDetailContent(showsMap: showsMap, hasLocation: data.hasLocation,
            usesEdgeToEdgeHero: usesEdgeToEdgeHero, isPresentedInMapSheet: isPresentedInMapSheet,
            hasLocationInfo: data.hasLocationInfo, locationIsApproximate: data.locationIsApproximate,
            hasEvents: hasEvents, hasNearbyStages: !nearby.isEmpty,
            isTitleVisible: isTitleVisible, unknownLocationLabel: labels.unknownLocation) {
            decorateMap(StageDetailScreenMap(data: data, labels: labels, usesEdgeToEdgeHero: usesEdgeToEdgeHero,
                attributionInset: attributionInset, onTitleVisibilityChange: onTitleVisibilityChange,
                onOpenMap: onOpenMap, preview: map))
        } header: { inline in
            StageDetailHeader(title: data.title, showsInlineIdentity: inline, onTitleVisibilityChange: onTitleVisibilityChange) {
                data.badge.view(size: 40)
            } tags: {
                StageDetailScreenTags(tags: data.tags, appearance: .inline)
            } info: { information(approximate: data.locationIsApproximate) }
        } sheetHeader: {
            StageDetailSheetHeader(title: data.title, metadata: data.metadata, usesCompactHeader: compactHeader,
                approximateLocationLabel: data.locationIsApproximate ? labels.approximateLocation : nil,
                hasLocationInfo: data.hasLocationInfo, hasEvents: hasEvents, locationInfoLabel: labels.locationInformation,
                onTitleVisibilityChange: onTitleVisibilityChange, badge: { data.badge.view(size: 40) },
                info: { information(approximate: false) }, showsLocationInfo: initiallyExpandedInformation)
        } events: {
            StageDetailEventsSection(days: days, selectedDay: $selectedDay, pickerLabel: labels.date) {
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    VStack(spacing: 0) {
                        eventLink(event.id, StageDetailScreenEventLabel(event: event,
                            artwork: eventArtwork(event.id), accessories: eventAccessories(event.id)))
                            .buttonStyle(.plain).padding(.horizontal, -16)
                            .accessibilityIdentifier("stage-event-\(event.id)")
                        if index < events.count - 1 { StageDetailEventSeparator() }
                    }
                }
            }
        } nearby: {
            StageNearbySection(title: labels.nearby) {
                ForEach(Array(nearby.enumerated()), id: \.element.id) { index, place in
                    nearbyLink(place.id, StageNearbyRow(title: place.title, walkTimeAndDistance: place.walkTimeAndDistance) {
                        place.badge.view(size: 30)
                    })
                    .buttonStyle(.plain).accessibilityIdentifier(place.accessibilityIdentifier ?? "stage-nearby-\(place.id)")
                    if index < nearby.count - 1 { Divider().padding(.leading, 42) }
                }
            }
        }
    }

    private func information(approximate: Bool) -> some View {
        StageLocationInfo(description: data.description,
            approximateLocationLabel: approximate ? labels.approximateInformation : nil) {
            ForEach(data.links) { link in Link(link.title, destination: link.destination) }
        }
    }
}
