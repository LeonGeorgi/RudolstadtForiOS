import SwiftUI

struct ScheduleScreen: View {

    private let isPersonalPlan: Bool

    @Environment(\.festivalEdition) private var edition
    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @EnvironmentObject var recommendations: RecommendationStore
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var profile: FestivalProfileStore

    @State private var selectedDay: String?
    @State private var personalPlanFilter: ScheduleFilter = .saved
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

    private var displayedDays: [ScheduleScreenDay] {
        let calendar = dataStore.metadata.calendar
        return days.map { day in
            ScheduleScreenDay(
                id: day.id,
                shortLabel: day.label(calendar: calendar, locale: locale),
                label: day.scheduleLabel(calendar: calendar, locale: locale)
            )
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

    var body: some View {
        ScheduleScreenContent(
            days: displayedDays, selectedDay: $selectedDay, isPersonalPlan: isPersonalPlan,
            showsDayTabs: settings.scheduleDaySelectionStyle == .tabs
        ) {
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
        } planLink: {
            NavigationLink(value: AppNavigationRoute.personalPlan(selectedDay: selectedDay)) {
                Label("schedule.plan.title", systemImage: "calendar.badge.checkmark")
            }
        } displayControl: {
            ScheduleDisplayControl(showsTimeline: settings.scheduleDisplayMode == .timeline) {
                settings.toggleScheduleDisplayMode()
            }
            .appPopoverTip(
                DiscoverabilityTips.scheduleViewMode,
                currentTipID: tipSequencer.currentTipID,
                arrowEdge: .top
            )
        } filterControl: {
            filterMenu
        }
        .onAppear { ensureSelectedDay() }
        .onChange(of: days.map(\.id), initial: false) { _, _ in ensureSelectedDay() }
    }

    private var filterMenu: some View {
        ScheduleFilterControl(isPersonalPlan: isPersonalPlan, isActive: selectedFilter != .all) {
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
        }
        .appPopoverTip(
            DiscoverabilityTips.scheduleFilters,
            currentTipID: isPersonalPlan ? nil : tipSequencer.currentTipID,
            arrowEdge: .top
        )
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

    var storedCode: Int {
        switch self {
        case .all: return 0
        case .interesting: return 1
        case .optimal: return 2
        case .saved: return 3
        }
    }
    init(storedCode: Int) {
        switch storedCode {
        case 1: self = .interesting
        case 2: self = .optimal
        case 3: self = .saved
        default: self = .all
        }
    }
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
