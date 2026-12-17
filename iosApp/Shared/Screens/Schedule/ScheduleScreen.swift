import RudolstadtCore
import SwiftUI

struct ScheduleScreen: View {

    private let isPersonalPlan: Bool

    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @EnvironmentObject var recommendations: RecommendationStore
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var profile: FestivalProfileStore

    @State private var selectedDay: String?
    @State private var personalPlanFilter: ScheduleFilter = .saved
    @EnvironmentObject private var dataStore: DataStore

    init(isPersonalPlan: Bool = false, selectedDay: String? = nil) {
        self.isPersonalPlan = isPersonalPlan
        self._selectedDay = State(initialValue: selectedDay)
    }

    private var selectedFilter: ScheduleFilter {
        if isPersonalPlan {
            return personalPlanFilter == .optimal && !dataStore.supportsAutomaticPlanning
                ? .saved : personalPlanFilter
        }
        let filter = settings.scheduleFilter(for: dataStore.metadata.identity)
        return filter == .optimal && !dataStore.supportsAutomaticPlanning ? .all : filter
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
            showsDayTabs: settings.scheduleDaySelectionStyle == .tabs,
            showsFilterControl: !isPersonalPlan || dataStore.supportsAutomaticPlanning
        ) {
            switch presenter.shownEvents {
            case .loading:
                if selectedFilter == .optimal {
                    Text("recommendations.loading")
                } else {
                    Text("events.loading")
                }
            case .failure(let reason):
                Text(reason.localizedDescription).multilineTextAlignment(.center).padding()
            case .success(let events):
                ScheduleContentView(
                    events: events,
                    displayMode: isPersonalPlan ? .list : settings.scheduleDisplayMode,
                    selectedDay: $selectedDay,
                    showsPlanTransitions: isPersonalPlan,
                    filter: selectedFilter,
                    emptyState: emptyDay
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
        } filterControl: {
            if isPersonalPlan {
                PersonalPlanRecommendationsButton(
                    isOn: Binding(
                        get: { selectedFilter == .optimal },
                        set: { personalPlanFilter = $0 ? .optimal : .saved }
                    )
                )
            } else {
                filterMenu
            }
        }
        .modifier(ScheduleBookmarkUndo(filter: selectedFilter))
        .onAppear { ensureSelectedDay() }
        .onChange(of: days.map(\.id), initial: false) { _, _ in ensureSelectedDay() }
    }

    private var emptyDay: ScheduleEmptyDay {
        let day = days.first { $0.id == selectedDay } ?? days.first
        let date = day?.calendarDate(in: dataStore.metadata.calendar)
        let dayName = date?.formatted(Date.VerbatimFormatStyle(
            format: "\(weekday: .wide)", locale: locale, timeZone: dataStore.metadata.calendar.timeZone,
            calendar: dataStore.metadata.calendar))
        let filtered = !isPersonalPlan && selectedFilter != .all
        return ScheduleEmptyDay(dayName: dayName, hasOtherDays: days.count > 1,
            clearFilters: filtered ? {
                settings.setScheduleFilter(.all, for: dataStore.metadata.identity)
            } : nil)
    }

    private var filterMenu: some View {
        ScheduleFilterControl(isActive: selectedFilter != .all) {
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
                if dataStore.supportsAutomaticPlanning {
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

    private func ensureSelectedDay() {
        guard !days.isEmpty else { selectedDay = nil; return }
        if !days.contains(where: { $0.id == selectedDay }) {
            selectedDay = FestivalDays.shared.current(
                days: days.map(\.date), now: Date.now.timeIntervalSince1970
            )?.id ?? days.first?.id
        }
    }

}

enum ScheduleFilter: String, Equatable {
    case saved, optimal, interesting, all

    func canHideAfterRemoval(artistRating: Int) -> Bool {
        switch self {
        case .all: return false
        case .interesting: return artistRating <= 0
        case .saved, .optimal: return true
        }
    }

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

struct SchedulePresenter {
    let festivalData: FestivalData
    let recommendationState: RecommendationState
    let scheduleFilterType: ScheduleFilter
    let profileState: ProfileState

    var shownEvents: LoadingEntity<[Event]> {
        let state = SchedulePresentation.shared.shown(
            events: festivalData.events, filter: scheduleFilterType.rawValue,
            profile: profileState, recommendation: recommendationState)
        switch state.phase {
        case .ready: return .success(state.events)
        case .failed:
            return .failure(FailureReason(rawValue: state.failure ?? "") ?? .couldNotLoadFromFile)
        default: return .loading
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

struct ScheduleBookmarkRemoval: Identifiable {
    let id = UUID()
    let event: Event
    private let storeID: ObjectIdentifier
    private let ownerID: String?

    @MainActor init(event: Event, profile: FestivalProfileStore) {
        self.event = event
        storeID = ObjectIdentifier(profile)
        ownerID = profile.activeOwnerID
    }

    @MainActor func canRestore(in profile: FestivalProfileStore) -> Bool {
        storeID == ObjectIdentifier(profile) && ownerID == profile.activeOwnerID
            && profile.userDataPolicy.savedEvents == .editable && !profile.isEventSaved(event.id)
    }

    @MainActor func restore(in profile: FestivalProfileStore) {
        guard canRestore(in: profile) else { return }
        profile.toggleSavedEvent(event)
    }
}

struct ScheduleBookmarkContext {
    let filter: ScheduleFilter
    @Binding var removal: ScheduleBookmarkRemoval?

    @MainActor func rememberRemoval(_ event: Event, in profile: FestivalProfileStore) {
        guard filter.canHideAfterRemoval(artistRating: profile.rating(for: event.artist.id)) else { return }
        removal = ScheduleBookmarkRemoval(event: event, profile: profile)
    }
}

struct ScheduleBookmarkUndo: ViewModifier {
    let filter: ScheduleFilter
    @EnvironmentObject private var profile: FestivalProfileStore
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var removal: ScheduleBookmarkRemoval?

    func body(content: Content) -> some View {
        content
            .environment(\.scheduleBookmarkContext, ScheduleBookmarkContext(filter: filter, removal: $removal))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // A synced profile may publish the result after the tap.
                if let removal, removal.canRestore(in: profile) {
                    let event = removal.event
                    let time = event.knownDate == nil ? event.timeAsString : "\(event.shortWeekDay), \(event.timeAsString)"
                    ScheduleBookmarkUndoBar(title: event.artist.formattedName, time: time) {
                        removal.restore(in: profile)
                        self.removal = nil
                    }
                    .task(id: voiceOver) {
                        guard !voiceOver else { return }
                        do { try await Task.sleep(for: .seconds(8)) } catch { return }
                        if self.removal?.id == removal.id { self.removal = nil }
                    }
                    .onDisappear {
                        if self.removal?.id == removal.id { self.removal = nil }
                    }
                    .id(removal.id)
                }
            }
            .onChange(of: profile.activeOwnerID) { removal = nil }
            .onChange(of: filter) { removal = nil }
    }
}
