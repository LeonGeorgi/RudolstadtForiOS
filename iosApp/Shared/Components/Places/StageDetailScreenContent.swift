import SwiftUI

struct DetailStageBadgeData {
    var code: String?
    var systemImage = "mappin"
    var color: Color

    func view(size: CGFloat) -> StageNumberBadge {
        StageNumberBadge(code: code, systemImage: systemImage, backgroundColor: color, size: size)
    }
}

struct DetailLink: Identifiable {
    let id: String
    let title: String
    let destination: URL
    var inAppBrowser = false
}

struct StageDetailScreenData {
    var title: String
    var badge: DetailStageBadgeData
    var tags: [Tag] = []
    var description: String?
    var links: [DetailLink] = []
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
            StageDetailMap(
                title: data.title, usesEdgeToEdgeHero: usesEdgeToEdgeHero, attributionInset: attributionInset,
                onTitleVisibilityChange: onTitleVisibilityChange, preview: preview
            ) { StageDetailScreenTags(tags: data.tags, appearance: .overImage) }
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

struct StageDetailScreenContent<
    Map: View, EventItem: Identifiable, NearbyItem: Identifiable, EventLink: View, NearbyLink: View
>: View {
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
    let events: [EventItem]
    let nearby: [NearbyItem]
    let onTitleVisibilityChange: (Bool) -> Void
    let onOpenMap: () -> Void
    @ViewBuilder let map: (CGFloat) -> Map
    @ViewBuilder let eventLink: (EventItem) -> EventLink
    @ViewBuilder let nearbyLink: (NearbyItem) -> NearbyLink
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                mapSection
                headerSection
                if hasEvents { eventsSection.padding(.top, isPresentedInMapSheet ? 12 : 18) }
                if !nearby.isEmpty { nearbySection.padding(.top, 20) }
            }
            .padding(.bottom, 28)
        }
        .ignoresSafeArea(.container, edges: usesEdgeToEdgeHero ? .top : [])
        .modifier(DetailTopScrollEdgeEffect(isHidden: usesEdgeToEdgeHero && isTitleVisible))
    }

    @ViewBuilder private var mapSection: some View {
        if showsMap && data.hasLocation {
            StageDetailScreenMap(
                data: data, labels: labels, usesEdgeToEdgeHero: usesEdgeToEdgeHero,
                attributionInset: attributionInset, onTitleVisibilityChange: onTitleVisibilityChange,
                onOpenMap: onOpenMap, preview: map
            )
            .padding(.top, usesEdgeToEdgeHero ? 0 : 16)
        } else if !data.hasLocation {
            Label {
                labels.unknownLocation
            } icon: {
                Image(systemName: "mappin.slash")
            }
            .foregroundStyle(.secondary).padding()
        }
    }

    @ViewBuilder private var headerSection: some View {
        if isPresentedInMapSheet {
            StageDetailSheetHeader(
                title: data.title, metadata: data.metadata,
                usesCompactHeader: !dynamicTypeSize.isAccessibilitySize,
                approximateLocationLabel: data.locationIsApproximate ? labels.approximateLocation : nil,
                hasLocationInfo: data.hasLocationInfo, hasEvents: hasEvents,
                locationInfoLabel: labels.locationInformation,
                onTitleVisibilityChange: onTitleVisibilityChange, badge: { data.badge.view(size: 40) },
                info: { information(approximate: false) }, showsLocationInfo: initiallyExpandedInformation
            )
            .padding(.horizontal, 16).padding(.top, 8)
        } else if !usesEdgeToEdgeHero || data.hasLocationInfo || data.locationIsApproximate {
            StageDetailHeader(
                title: data.title, showsInlineIdentity: !usesEdgeToEdgeHero,
                onTitleVisibilityChange: onTitleVisibilityChange
            ) {
                data.badge.view(size: 40)
            } tags: {
                StageDetailScreenTags(tags: data.tags, appearance: .inline)
            } info: {
                information(approximate: data.locationIsApproximate)
            }
            .padding(.horizontal, 16).padding(.top, usesEdgeToEdgeHero ? 16 : 20)
        }
    }

    private var eventsSection: some View {
        StageDetailEventsSection(days: days, selectedDay: $selectedDay, pickerLabel: labels.date) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                VStack(spacing: 0) {
                    eventLink(event).buttonStyle(.plain).padding(.horizontal, -16)
                        .accessibilityIdentifier("stage-event-\(event.id)")
                    if index < events.count - 1 { StageDetailEventSeparator() }
                }
            }
        }
    }

    private var nearbySection: some View {
        StageNearbySection(title: labels.nearby) {
            ForEach(Array(nearby.enumerated()), id: \.element.id) { index, place in
                nearbyLink(place).buttonStyle(.plain).accessibilityIdentifier("stage-nearby-\(place.id)")
                if index < nearby.count - 1 { Divider().padding(.leading, 42) }
            }
        }
    }

    private func information(approximate: Bool) -> some View {
        StageLocationInfo(
            description: data.description,
            approximateLocationLabel: approximate ? labels.approximateInformation : nil
        ) { ForEach(data.links) { link in Link(link.title, destination: link.destination) } }
    }
}
