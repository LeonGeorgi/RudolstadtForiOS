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

    private enum Layout {
        #if os(iOS)
        static let mapAttributionInset = StageMapPreview.attributionInset
        #else
        static let mapParallaxFactor = 0.25
        static let mapAttributionInset: CGFloat = 0
        #endif
    }

    private static let distanceFormatter: MeasurementFormatter = {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.unitStyle = .short
        return formatter
    }()
    private static let walkTimeFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.minute]
        formatter.maximumUnitCount = 1
        formatter.unitsStyle = .short
        return formatter
    }()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.festivalData) private var festivalData
    private var hero = DetailHeroLayout()
    @Environment(\.isPresentedInMapSheet) private var isPresentedInMapSheet
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    @State private var isStageTitleVisible = true
    @State private var localSelectedDay = ""
    @State private var isShowingInteractiveMap = false

    private var usesEdgeToEdgeHero: Bool { showsMap && stage.hasLocation && hero.usesEdgeToEdgeHero }

    private var navigationBarBackgroundVisibility: Visibility {
        usesEdgeToEdgeHero && isStageTitleVisible ? .hidden : .automatic
    }

    private var selectedDay: Binding<String> { programDaySelection ?? $localSelectedDay }

    private var usesCompactHeader: Bool { isPresentedInMapSheet && !dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        let data = screenData
        let catalog = festivalData.programDetails
        let days = catalog.placeDays(id: stage.placeKey).sorted { $0.dayID < $1.dayID }
        let selected = days.first { $0.dayID == selectedDay.wrappedValue }
        let nearby = showsNearbyStages ? catalog.nearby(id: stage.placeKey) : []
        StageDetailScreenContent(
            data: data, showsMap: showsMap, usesEdgeToEdgeHero: usesEdgeToEdgeHero,
            isPresentedInMapSheet: isPresentedInMapSheet, attributionInset: Layout.mapAttributionInset,
            isTitleVisible: isStageTitleVisible,
            days: days.map { StageDetailDay(id: $0.dayID, label: dayLabel($0.dayID)) },
            selectedDay: selectedDay, events: selected?.events ?? [], nearby: nearby,
            onTitleVisibilityChange: { isStageTitleVisible = $0 },
            onOpenMap: { isShowingInteractiveMap = true }
        ) { offset in
            stageMapPreview(scrollOffset: offset)
        } eventLink: { event in
            navigationLink(
                route: festivalData.eventDestination(
                    event, alwaysShowDetails: settings.alwaysShowEventDetails)
            ) { eventLabel(event) }
        } nearbyLink: { neighbor in
            let place = neighbor.place
            navigationLink(route: .stage(id: place.id, highlightedEventId: nil)) {
                StageNearbyRow(
                    title: place.localizedName, walkTimeAndDistance: walkTimeAndDistance(neighbor.transfer)
                ) { badgeData(place).view(size: 30) }
            }
        }
        .navigationTitle(usesCompactHeader || !isStageTitleVisible ? stage.localizedName : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(navigationBarBackgroundVisibility, for: .navigationBar)
        .toolbar {
            if usesCompactHeader {
                ToolbarItem(placement: .principal) {
                    StageDetailCompactTitle(data: data)
                }
            }
            if stage.hasLocation {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        StageMapView.openInMaps(stage: stage)
                    } label: {
                        Label("site_plan.show_geographic_location", systemImage: "map")
                    }
                    .labelStyle(.iconOnly).accessibilityIdentifier("stage-open-in-maps")
                }
            }
        }
        .onAppear {
            if !days.contains(where: { $0.dayID == selectedDay.wrappedValue }) {
                selectedDay.wrappedValue = initialSelectedDay()
            }
        }
        .sheet(isPresented: $isShowingInteractiveMap) {
            StageDetailInteractiveMap(stage: stage).presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private func eventLabel(_ event: Event) -> some View {
        let state = EventContextPreviewState(event: event, profile: profile, friends: friends, settings: settings)
        return StageDetailEventRow(isHighlighted: highlightedEventId == event.id) {
            StageEventRowContent(
                artistName: event.artist.formattedName, time: event.timeAsString,
                tag: event.tag?.localizedName.uppercased()
            ) {
                ArtistListRowImage(artist: event.artist)
            } accessories: {
                EventAccessories(event: event, state: state)
            }
            .accessibilityIdentifier("event-\(event.id)")
        }
        .eventContextMenu(event: event, state: state)
    }

    private func initialSelectedDay() -> String {
        festivalData.programDetails.initialPlaceDay(
            id: stage.placeKey, highlighted: highlightedEventId.map { KotlinLong(value: Int64($0)) },
            days: festivalData.days.map(\.date), now: Date.now.timeIntervalSince1970)
    }

    private func badgeData(_ stage: Stage) -> DetailStageBadgeData {
        DetailStageBadgeData(
            code: stage.displayCode, systemImage: stage.mapCategory?.systemImageName ?? "mappin",
            color: StageNumber.baseColor(for: stage, colorScheme: colorScheme))
    }

    private var screenData: StageDetailScreenData {
        var tags: [StageDetailScreenData.Tag] = []
        if let area = stage.area {
            tags.append(.init(id: "area", title: area.localizedName, systemImage: "map"))
        }
        if let category = stage.admissionCategory {
            tags.append(.init(id: "admission", title: category.title.resolved(), systemImage: "ticket"))
        }
        return StageDetailScreenData(
            title: stage.localizedName, badge: badgeData(stage), tags: tags,
            description: stage.localizedDescription,
            links: festivalData.features.prepared?.locations.links[stage.placeKey]?.compactMap(\.detailLink) ?? [],
            hasLocation: stage.hasLocation, locationIsApproximate: stage.locationIsApproximate)
    }

    private func dayLabel(_ day: String) -> String {
        festivalData.days.first { $0.id == day }?.label(calendar: festivalData.metadata?.calendar ?? .current)
            ?? day
    }

    private func stageMapPreview(scrollOffset: CGFloat = 0) -> some View {
        #if os(iOS)
        StageMapPreview(stage: stage)
        #else
        StageMapView(
            stage: stage, verticalContentOffset: reduceMotion ? 0 : scrollOffset * Layout.mapParallaxFactor)
        #endif
    }

    @ViewBuilder private func navigationLink<Label: View>(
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

    private func walkTimeAndDistance(_ transfer: Transfer) -> String {
        let distance = Self.distanceFormatter.string(
            from: Measurement(value: transfer.distanceInMeters, unit: UnitLength.meters))
        let seconds = TimeInterval(transfer.walkingMinutes) * 60
        let time = Self.walkTimeFormatter.string(from: seconds) ?? "\(transfer.walkingMinutes) min"
        return "\(time) · \(distance)"
    }
}

extension NearbyPlace: @retroactive Identifiable {
    public var id: FestivalPlaceID { place.id }
}

#if DEBUG
struct StageDetailView_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        NavigationStack {
            StageDetailView(stage: previewStage, highlightedEventId: 350)
                .navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewMockEnvironment(suiteName: "StageDetailViewPreview")
    }

    @MainActor private static var previewStage: Stage {
        PreviewMockData.festivalData.stages.first { $0.id == 44 } ?? PreviewMockData.mainStage
    }
}
#endif
