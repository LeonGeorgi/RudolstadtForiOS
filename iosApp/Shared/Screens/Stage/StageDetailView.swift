import Foundation
import RudolstadtCore
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

struct StageDetailView: View {
    let stage: Stage
    let highlightedEventId: Int?
    var showsMap = true
    var showsNearbyStages = true
    var navigate: ((AppNavigationRoute) -> Void)? = nil
    var programDaySelection: Binding<String>? = nil

    @Environment(\.festivalData) private var festivalData

    var body: some View {
        let events = Dictionary(
            uniqueKeysWithValues: festivalData.programDetails.placeDays(
                id: stage.id.coreID
            ).map { ($0.dayID, $0.events) })
        let distances =
            showsNearbyStages
            ? festivalData.programDetails.nearby(id: stage.id.coreID)
                .map { StageDistance(stage: $0.place, transfer: StageTransferEstimate($0.transfer)) }
            : []
        StageDetailAdapter(
            stage: stage, highlightedEventId: highlightedEventId, showsMap: showsMap,
            navigate: navigate, programDaySelection: programDaySelection,
            eventsByDay: events, days: events.keys.sorted(), stageDistances: distances)
    }
}

private struct StageDetailAdapter: View {
    private enum Layout {
        #if os(iOS)
        static let mapAttributionInset = StageMapPreview.attributionInset
        #else
        static let mapParallaxFactor = 0.25
        static let mapAttributionInset: CGFloat = 0
        #endif
    }

    fileprivate static let distanceFormatter: MeasurementFormatter = {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.unitStyle = .short
        return formatter
    }()
    fileprivate static let walkTimeFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.minute]
        formatter.maximumUnitCount = 1
        formatter.unitsStyle = .short
        return formatter
    }()

    let stage: Stage
    let highlightedEventId: Int?
    var showsMap = true
    var navigate: ((AppNavigationRoute) -> Void)? = nil
    var programDaySelection: Binding<String>? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.festivalData) private var festivalData
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.isPresentedInMapSheet) private var isPresentedInMapSheet
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    @State private var isStageTitleVisible = true
    @State private var localSelectedDay = ""
    @State private var isShowingInteractiveMap = false
    @StateObject private var tipSequencer = TipSequencer(
        DiscoverabilityTipSequences.stageDetailScreen
    )

    let eventsByDay: [String: [Event]]
    let days: [String]
    let stageDistances: [StageDistance]
    private var hasEvents: Bool { !eventsByDay.isEmpty }

    private var usesEdgeToEdgeHero: Bool {
        showsMap && stage.hasLocation && isPhone
            && horizontalSizeClass == .compact
            && verticalSizeClass == .regular
            && !dynamicTypeSize.isAccessibilitySize
    }

    private var isPhone: Bool {
        #if canImport(UIKit)
            UIDevice.current.userInterfaceIdiom == .phone
        #else
            false
        #endif
    }

    private var navigationBarBackgroundVisibility: Visibility {
        usesEdgeToEdgeHero && isStageTitleVisible ? .hidden : .automatic
    }

    private var selectedDay: Binding<String> { programDaySelection ?? $localSelectedDay }

    private var usesCompactHeader: Bool {
        isPresentedInMapSheet && !dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        let selectedEvents = eventsByDay[selectedDay.wrappedValue] ?? []
        let events = Dictionary(uniqueKeysWithValues: selectedEvents.map { ($0.id, $0) })
        let nearby = Dictionary(uniqueKeysWithValues: stageDistances.map { ($0.stage.id.coreID, $0) })
        StageDetailScreenContent(data: screenData, showsMap: showsMap,
            usesEdgeToEdgeHero: usesEdgeToEdgeHero, isPresentedInMapSheet: isPresentedInMapSheet,
            attributionInset: Layout.mapAttributionInset, isTitleVisible: isStageTitleVisible,
            hasEvents: hasEvents, days: days.map { StageDetailDay(id: $0, label: dayLabel($0)) },
            selectedDay: selectedDay, events: selectedEvents.map {
                StageDetailScreenEvent(id: $0.id, artistName: $0.artist.formattedName, time: $0.timeAsString,
                    tag: $0.tag?.localizedName.uppercased(), isHighlighted: highlightedEventId == $0.id)
            }, nearby: stageDistances.map {
                StageDetailScreenNearby(id: $0.stage.id.coreID, title: $0.stage.localizedName,
                    walkTimeAndDistance: $0.walkTimeAndDistanceText, badge: badgeData($0.stage),
                    accessibilityIdentifier: "stage-nearby-\($0.stage.id)")
            }, onTitleVisibilityChange: { isStageTitleVisible = $0 },
            onOpenMap: { isShowingInteractiveMap = true }) { offset in
                stageMapPreview(scrollOffset: offset)
            } decorateMap: { map in
                map.appPopoverTip(DiscoverabilityTips.stageMapPreview,
                    currentTipID: tipSequencer.currentTipID, arrowEdge: .bottom)
            } eventArtwork: { id in
                if let event = events[id] { ArtistListRowImage(artist: event.artist) }
            } eventAccessories: { id in
                if let event = events[id] {
                    EventAccessories(event: event, state: contextState(event), style: .compact,
                        onToggleSaved: { profile.toggleSavedEvent(event) })
                }
            } eventLink: { id, label in
                if let event = events[id] {
                    navigationLink(route: festivalData.eventDestination(event, alwaysShowDetails: settings.alwaysShowEventDetails)) {
                        label.eventContextMenu(event: event, state: contextState(event),
                            onToggleSaved: { profile.toggleSavedEvent(event) })
                    }
                }
            } nearbyLink: { id, label in
                if let place = nearby[id] {
                    navigationLink(route: .stage(id: place.stage.id, highlightedEventId: nil)) { label }
                }
            }
        .accessibilityIdentifier("stage-detail-\(stage.id)")
        .modifier(MapSheetNavigationBackground())
        .navigationTitle(usesCompactHeader || !isStageTitleVisible ? stage.localizedName : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(
            navigationBarBackgroundVisibility,
            for: .navigationBar
        )
        .toolbar {
            if usesCompactHeader {
                ToolbarItem(placement: .principal) {
                    StageDetailCompactTitle(title: stage.localizedName, metadata: sheetMetadata) {
                        StageNumber(stage: stage, size: 28)
                    }
                }
            }
            if stage.hasLocation {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        StageMapView.openInMaps(stage: stage)
                    } label: {
                        Label("site_plan.show_geographic_location", systemImage: "map")
                    }
                    .labelStyle(.iconOnly)
                    .accessibilityIdentifier("stage-open-in-maps")
                }
            }
        }
        .onAppear {
            if eventsByDay[selectedDay.wrappedValue] == nil {
                selectedDay.wrappedValue = initialSelectedDay()
            }
        }
        .sheet(isPresented: $isShowingInteractiveMap) {
            StageDetailInteractiveMap(stage: stage)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private func initialSelectedDay() -> String {
        festivalData.programDetails.initialPlaceDay(
            id: stage.id.coreID,
            highlighted: highlightedEventId.map { KotlinLong(value: Int64($0)) },
            days: festivalData.days.map(\.core.date), now: Date.now.timeIntervalSince1970)
    }

    private func badgeData(_ stage: Stage) -> DetailStageBadgeData {
        DetailStageBadgeData(code: stage.displayCode, systemImage: stage.mapCategory?.systemImageName ?? "mappin",
            color: StageNumber.baseColor(for: stage, colorScheme: colorScheme))
    }

    private var screenData: StageDetailScreenData {
        var tags: [StageDetailScreenData.Tag] = []
        if let area = stage.area { tags.append(.init(id: "area", title: area.localizedName, systemImage: "map")) }
        if let category = stage.admissionCategory {
            tags.append(.init(id: "admission", title: category.title.resolved(), systemImage: "ticket"))
        }
        return StageDetailScreenData(title: stage.localizedName, badge: badgeData(stage), tags: tags,
            description: stage.localizedDescription,
            links: (festivalData.features.placeDetails.value?.details(for: stage.id)?.links ?? []).map {
                DetailExternalLink(id: String(describing: $0.id), title: $0.title.resolved(), destination: $0.destination)
            }, hasLocation: stage.hasLocation, locationIsApproximate: stage.locationIsApproximate)
    }

    private var sheetMetadata: String? { screenData.metadata }

    private func contextState(_ event: Event) -> EventContextPreviewState {
        EventContextPreviewState(event: event, profile: profile, friends: friends, settings: settings)
    }

    private func dayLabel(_ day: String) -> String {
        festivalData.days.first { $0.id == day }?
            .label(calendar: festivalData.metadata?.calendar ?? .current) ?? day
    }

    private func stageMapPreview(scrollOffset: CGFloat = 0) -> some View {
        #if os(iOS)
        StageMapPreview(stage: stage)
        #else
        StageMapView(stage: stage, verticalContentOffset: reduceMotion ? 0 : scrollOffset * Layout.mapParallaxFactor)
        #endif
    }

    @ViewBuilder
    private func navigationLink<Label: View>(
        route: AppNavigationRoute, @ViewBuilder label: () -> Label
    ) -> some View {
        if let navigate {
            Button {
                navigate(route)
            } label: {
                label()
            }
        } else {
            NavigationLink(value: route, label: label)
        }
    }


}

private struct StageDistance: Identifiable {
    let stage: Stage
    let transfer: StageTransferEstimate

    var id: FestivalPlaceID {
        stage.id
    }

    var walkTimeAndDistanceText: String {
        let distanceString = StageDetailAdapter.distanceFormatter.string(
            from: Measurement(
                value: transfer.distanceInMeters,
                unit: UnitLength.meters
            )
        )
        let estimatedSeconds = TimeInterval(transfer.walkingMinutes * 60)
        let timeString =
            StageDetailAdapter.walkTimeFormatter.string(from: estimatedSeconds)
            ?? "\(transfer.walkingMinutes) min"
        return "\(timeString) · \(distanceString)"
    }
}

#if DEBUG
    struct StageDetailView_Previews: PreviewProvider {
        @MainActor
        static var previews: some View {
            NavigationStack {
                StageDetailView(
                    stage: previewStage,
                    highlightedEventId: 350
                )
                .navigationDestination(for: AppNavigationRoute.self) { _ in
                    EmptyView()
                }
            }
            .previewMockEnvironment(suiteName: "StageDetailViewPreview")
        }

        @MainActor
        private static var previewStage: Stage {
            PreviewMockData.festivalData.stages.first { $0.id == 44 }
                ?? PreviewMockData.mainStage
        }
    }
#endif
