import SwiftUI

struct ScheduleScreen: View {

    private let isPersonalPlan: Bool

    @Environment(\.festivalEdition) private var edition
    @Environment(\.festivalData) private var festivalData
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @EnvironmentObject var recommendations: RecommendationStore
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var profile: FestivalProfileStore

    @State private var selectedDay: String?
    @State private var personalPlanFilter: ScheduleFilter = .saved
    @ScaledMetric(relativeTo: .body) private var dayTabSize: CGFloat = 48
    @EnvironmentObject private var dataStore: DataStore
    @StateObject private var tipSequencer = TipSequencer(
        DiscoverabilityTipSequences.scheduleScreen
    )

    init(isPersonalPlan: Bool = false, selectedDay: String? = nil) {
        self.isPersonalPlan = isPersonalPlan
        self._selectedDay = State(initialValue: selectedDay)
    }

    private var selectedFilter: ScheduleFilter {
        if isPersonalPlan {
            return personalPlanFilter == .optimal && !dataStore.automaticPlanning.isSupported
                ? .saved : personalPlanFilter
        }
        let filter = settings.scheduleFilter(for: dataStore.metadata.identity)
        return filter == .optimal && !dataStore.automaticPlanning.isSupported ? .all : filter
    }

    private var days: [FestivalDay] { festivalData.days }

    private var scheduleTitle: Text {
        if let day = days.first(where: { $0.id == selectedDay }) {
            Text(dayLabel(day))
        } else {
            Text("schedule.title")
        }
    }

    private func dayPicker(shortLabels: Bool) -> some View {
        Picker("schedule.day.picker", selection: $selectedDay) {
            ForEach(days) { day in
                Text(
                    shortLabels
                        ? day.label(calendar: dataStore.metadata.calendar, locale: locale)
                        : dayLabel(day)
                )
                .accessibilityLabel(dayLabel(day))
                .tag(Optional(day.id))
            }
        }
        .accessibilityIdentifier("schedule-day-picker")
    }

    @ViewBuilder
    private func toolbarDayPicker(availableWidth: CGFloat) -> some View {
        let tabsWidth = CGFloat(days.count) * dayTabSize
        let fitsTabs = tabsWidth + 2 * dayTabSize + 32 <= availableWidth
        if #available(iOS 16.0, macOS 13.0, *) {
            ViewThatFits(in: .horizontal) {
                dayPicker(shortLabels: true)
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(minWidth: CGFloat(days.count) * dayTabSize)
                    .fixedSize(horizontal: true, vertical: false)

                dayPicker(shortLabels: false)
                    .pickerStyle(.menu)
                    .labelsHidden()
            }
            // Reserve room for the plan button and the system overflow button.
            // A flexible dropdown here would otherwise shrink before actions overflow.
            .frame(minWidth: fitsTabs ? tabsWidth : nil)
        } else {
            dayPicker(shortLabels: true)
                .pickerStyle(.segmented)
                .labelsHidden()
        }
    }

    private var presenter: SchedulePresenter {
        SchedulePresenter(
            festivalData: festivalData,
            recommendationState: recommendations.state,
            scheduleFilterType: selectedFilter,
            profileState: profile.state
        )
    }

    private var hasActiveFilter: Bool {
        selectedFilter != .all
    }

    var body: some View {
        GeometryReader { geometry in
            Group {
                switch presenter.shownEvents {
                case .loading:
                    if selectedFilter == .optimal {
                        Text("recommendations.loading")
                    } else {
                        Text("events.loading")
                    }
                case .failure(let reason):
                    Text("Failed to load: " + reason.rawValue)
                case .success(let events):
                    ScheduleContentView(
                        events: events,
                        displayMode: isPersonalPlan ? .list : settings.scheduleDisplayMode,
                        selectedDay: $selectedDay,
                        currentTipID: isPersonalPlan ? nil : tipSequencer.currentTipID,
                        showsPlanTransitions: isPersonalPlan
                    )
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if isPersonalPlan, !days.isEmpty {
                    dayPicker(shortLabels: true)
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 7)
                        .background(.bar)
                }
            }
            .accessibilityIdentifier(isPersonalPlan ? "schedule-personal-plan-screen" : "schedule-screen")
            .onAppear {
                ensureSelectedDay()
            }
            .onChange(of: days.map(\.id), initial: false) { _, _ in
                ensureSelectedDay()
            }
            .navigationTitle(
                isPersonalPlan ? Text("schedule.plan.title")
                    : settings.scheduleDaySelectionStyle == .tabs && !days.isEmpty
                        ? Text("") : scheduleTitle
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isPersonalPlan {
                    ToolbarItem(placement: .topBarLeading) {
                        NavigationLink(value: AppNavigationRoute.personalPlan(selectedDay: selectedDay)) {
                            Label("schedule.plan.title", systemImage: "calendar.badge.checkmark")
                        }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("schedule-personal-plan")
                    }
                }

                if !isPersonalPlan, !days.isEmpty {
                    if settings.scheduleDaySelectionStyle == .tabs {
                        if #available(iOS 27.0, macOS 26.1, *) {
                            ToolbarItem(placement: .topBarLeading) {
                                toolbarDayPicker(availableWidth: geometry.size.width)
                            }
                            .sharedBackgroundVisibility(.hidden)
                            .visibilityPriority(.high)
                        } else {
                            ToolbarItem(placement: .principal) {
                                toolbarDayPicker(availableWidth: geometry.size.width)
                            }
                        }
                    } else if #available(iOS 16.0, macOS 13.0, *) {
                        ToolbarTitleMenu {
                            dayPicker(shortLabels: false)
                        }
                    } else {
                        ToolbarItem(placement: .principal) {
                            dayPicker(shortLabels: false)
                                .pickerStyle(.menu)
                                .font(.headline)
                        }
                    }
                }

                if !isPersonalPlan && !dynamicTypeSize.isAccessibilitySize {
                    scheduleAction {
                        viewModeButton
                    }
                }

                scheduleAction(prioritizeVisibility: true) {
                    filterMenu
                }
            }
        }
    }

    @ToolbarContentBuilder
    private func scheduleAction<Content: View>(
        prioritizeVisibility: Bool = false,
        @ViewBuilder content: () -> Content
    ) -> some ToolbarContent {
        if #available(iOS 27.0, macOS 26.1, *), !isPersonalPlan {
            ToolbarItem(placement: .topBarTrailing, content: content)
                .visibilityPriority(prioritizeVisibility ? .high : .low)
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        } else if #available(iOS 16.0, macOS 13.0, *), !isPersonalPlan {
            ToolbarItem(placement: .secondaryAction, content: content)
        } else {
            ToolbarItem(placement: .topBarTrailing, content: content)
        }
    }

    private var viewModeButton: some View {
        Button {
            settings.toggleScheduleDisplayMode()
        } label: {
            if settings.scheduleDisplayMode == .timeline {
                Label(
                    "schedule.list.button",
                    systemImage: "list.bullet"
                )
            } else {
                Label(
                    "schedule.timeline.button",
                    systemImage: "calendar.day.timeline.left"
                )
            }
        }
        .labelStyle(.iconOnly)
        .appPopoverTip(
            DiscoverabilityTips.scheduleViewMode,
            currentTipID: tipSequencer.currentTipID,
            arrowEdge: .top
        )
    }

    private var filterMenu: some View {
        Menu {
            if isPersonalPlan {
                if dataStore.automaticPlanning.isSupported {
                    Toggle("schedule.plan.show_recommendations", isOn: Binding(
                        get: { selectedFilter == .optimal },
                        set: { personalPlanFilter = $0 ? .optimal : .saved }
                    ))
                    .accessibilityIdentifier("personal-plan-show-recommendations")
                }
            } else {
                Picker(
                    "filter.button",
                    selection: Binding<ScheduleFilter>(
                        get: { selectedFilter },
                        set: { type in
                            settings.setScheduleFilter(type, for: dataStore.metadata.identity)
                        }
                    )
                ) {
                    Text("schedule.type.saved")
                        .tag(ScheduleFilter.saved)
                    if dataStore.automaticPlanning.isSupported {
                        Text("schedule.type.optimal")
                            .tag(ScheduleFilter.optimal)
                    }
                    Text("schedule.type.interesting")
                        .tag(ScheduleFilter.interesting)
                    Text("schedule.type.all")
                        .tag(ScheduleFilter.all)
                }
            }
        } label: {
            Label {
                Text("filter.button")
            } icon: {
                if isPersonalPlan {
                    Image(systemName: "ellipsis")
                } else {
                    FilterToolbarIcon(isActive: hasActiveFilter)
                }
            }
        }
        .labelStyle(.iconOnly)
        .accessibilityLabel(Text("filter.button"))
        .appPopoverTip(
            DiscoverabilityTips.scheduleFilters,
            currentTipID: isPersonalPlan ? nil : tipSequencer.currentTipID,
            arrowEdge: .top
        )
    }

    private func dayLabel(_ day: FestivalDay) -> String {
        day.scheduleLabel(calendar: dataStore.metadata.calendar, locale: locale)
    }

    private func ensureSelectedDay() {
        guard !days.isEmpty else { selectedDay = nil; return }
        if !days.contains(where: { $0.id == selectedDay }) {
            let now = Date.now
            selectedDay = days.first { now >= $0.interval.start && now < $0.interval.end }?.id ?? days.first?.id
        }
    }

}

enum ScheduleFilter: String, Equatable {
    case saved, optimal, interesting, all
}

#if DEBUG
struct ScheduleScreen_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        NavigationStack {
            ScheduleScreen()
                .navigationDestination(for: AppNavigationRoute.self) { _ in
                    EmptyView()
                }
        }
        .previewMockEnvironment(suiteName: "ScheduleScreenPreview")
    }
}
#endif
