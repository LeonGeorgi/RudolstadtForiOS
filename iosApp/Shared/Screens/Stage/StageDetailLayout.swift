import SwiftUI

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

struct StageDetailLayout<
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
    let days: [StageDetailDay]
    @Binding var selectedDay: String
    let events: [EventItem]
    let nearby: [NearbyItem]
    let onTitleVisibilityChange: (Bool) -> Void
    let onOpenMap: () -> Void
    @ViewBuilder let map: (CGFloat) -> Map
    @ViewBuilder let eventLink: (EventItem) -> EventLink
    @ViewBuilder let nearbyLink: (NearbyItem) -> NearbyLink

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                mapSection
                headerSection
                if !days.isEmpty { eventsSection.padding(.top, isPresentedInMapSheet ? 12 : 18) }
                if !nearby.isEmpty { nearbySection.padding(.top, 20) }
            }
            .padding(.bottom, 28)
        }
        .ignoresSafeArea(.container, edges: usesEdgeToEdgeHero ? .top : [])
        .modifier(DetailTopScrollEdgeEffect(isHidden: usesEdgeToEdgeHero && isTitleVisible))
    }

    @ViewBuilder private var mapSection: some View {
        if showsMap && data.hasLocation {
            Button(action: onOpenMap) {
                StageDetailMap(
                    title: data.title, usesEdgeToEdgeHero: usesEdgeToEdgeHero,
                    attributionInset: attributionInset, onTitleVisibilityChange: onTitleVisibilityChange,
                    preview: map
                ) { tags(.overImage) }
            }
            .buttonStyle(.plain).accessibilityLabel(labels.map).accessibilityIdentifier("stage-map-preview")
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
                data: data, labels: labels, hasEvents: !days.isEmpty,
                onTitleVisibilityChange: onTitleVisibilityChange, showsLocationInfo: initiallyExpandedInformation)
            .padding(.horizontal, 16).padding(.top, 8)
        } else if !usesEdgeToEdgeHero || data.hasLocationInfo || data.locationIsApproximate {
            VStack(spacing: 10) {
                if !usesEdgeToEdgeHero {
                    tags(.inline)
                    HStack(alignment: .center, spacing: 12) {
                        data.badge.view(size: 40)
                        Text(data.title).font(.system(size: 32, weight: .bold, design: .rounded)).lineLimit(3)
                            .minimumScaleFactor(0.78)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .onDetailTitleVisibilityChange(onTitleVisibilityChange)
                }
                StageLocationInfo(
                    data: data, approximateLocationLabel: data.locationIsApproximate ? labels.approximateInformation : nil
                )
                .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16).padding(.top, usesEdgeToEdgeHero ? 16 : 20)
        }
    }

    @ViewBuilder private func tags(_ appearance: DetailTag.Appearance) -> some View {
        if !data.tags.isEmpty {
            DetailTags {
                ForEach(data.tags) { tag in
                    DetailTag(title: tag.title, systemImage: tag.systemImage, appearance: appearance)
                }
            }
        }
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            StageDayPicker(days: days, selectedDay: $selectedDay, pickerLabel: labels.date)
            LazyVStack(spacing: 0) {
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    VStack(spacing: 0) {
                        eventLink(event).buttonStyle(.plain).padding(.horizontal, -16)
                            .accessibilityIdentifier("stage-event-\(event.id)")
                        if index < events.count - 1 {
                            Divider().padding(.leading, 16 + FestivalListRowStyle.imageWidth + FestivalListRowStyle.columnSpacing)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private var nearbySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            labels.nearby.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(nearby.enumerated()), id: \.element.id) { index, place in
                    nearbyLink(place).buttonStyle(.plain).accessibilityIdentifier("stage-nearby-\(place.id)")
                    if index < nearby.count - 1 { Divider().padding(.leading, 42) }
                }
            }
        }
        .padding(16)
    }
}
