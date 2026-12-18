//
//  ScheduleScreen.swift
//  RudolstadtForiOS
//
//  Created by Leon on 22.02.20.
//  Copyright © 2020 Leon Georgi. All rights reserved.
//

import RudolstadtCore
import SwiftUI

struct ScheduleScreen: View {

    private let isPersonalPlan: Bool

    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @EnvironmentObject var recommendations: RecommendationStore
    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var profile: FestivalProfileStore

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isShowingUnplacedEvents = false
    @State private var unplacedNavigationPath = [AppNavigationRoute]()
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

    private var dayIndex: Int? { days.firstIndex { $0.id == selectedDay } ?? days.indices.first }

    private var displayedDays: [ScheduleScreenDay] {
        let calendar = dataStore.metadata.calendar
        return days.map { day in
            ScheduleScreenDay(
                id: day.id, shortLabel: day.label(calendar: calendar, locale: locale),
                label: day.scheduleLabel(calendar: calendar, locale: locale))
        }
    }

    var body: some View {
        let filter = selectedFilter
        let schedule = filter.shown(
            events: festivalData.events, profile: profile.state, recommendation: recommendations.state)
        Group {
            switch schedule.phase {
            case .ready:
                program(schedule.events)
            case .failed:
                Text(FailureReason.couldNotLoadFromFile.localizedDescription)
                    .multilineTextAlignment(.center).padding()
            default:
                let title: LocalizedStringKey = filter == .optimal ? "recommendations.loading" : "events.loading"
                Text(title)
            }
        }
        .modifier(navigation)
        .modifier(ScheduleBookmarkUndo(filter: filter))
        .onAppear { ensureSelectedDay() }
        .onChange(of: days.map(\.id), initial: false) { _, _ in ensureSelectedDay() }
    }

    private var navigation: some ViewModifier {
        ScheduleNavigation(
            days: displayedDays, selectedDay: $selectedDay, isPersonalPlan: isPersonalPlan,
            showsDayTabs: settings.scheduleDaySelectionStyle == .tabs,
            showsFilterControl: !isPersonalPlan || dataStore.supportsAutomaticPlanning,
            displayControl: ScheduleDisplayControl(showsTimeline: settings.scheduleDisplayMode == .timeline) {
                settings.toggleScheduleDisplayMode()
            }
        ) {
            NavigationLink(value: AppNavigationRoute.personalPlan(selectedDay: selectedDay)) {
                Label("schedule.plan.title", systemImage: "calendar.badge.checkmark")
            }
        } filterControl: {
            if isPersonalPlan {
                PersonalPlanRecommendationsButton(
                    isOn: Binding(
                        get: { selectedFilter == .optimal },
                        set: { personalPlanFilter = $0 ? .optimal : .saved }))
            } else {
                filterMenu
            }
        }
    }

    @ViewBuilder private func program(_ events: [Event]) -> some View {
        let timeline = !isPersonalPlan && !dynamicTypeSize.isAccessibilitySize
            && settings.scheduleDisplayMode == .timeline
        let sections = timeline ? nil : ProgramSchedule.shared.sections(
            events: events, dayNumber: nil, dayID: selectedDay)
        let unplacedEvents: [Event] = isPersonalPlan
            ? [] : sections?.unplaced ?? ProgramSchedule.shared.unplaced(events: events)
        VStack(spacing: 0) {
            if !unplacedEvents.isEmpty {
                Button {
                    unplacedNavigationPath.removeAll()
                    isShowingUnplacedEvents = true
                } label: {
                    HStack {
                        Label("event.time.unplaced", systemImage: "calendar.badge.questionmark")
                        Spacer()
                        Text(String(unplacedEvents.count)).monospacedDigit()
                        Image(systemName: "chevron.right")
                    }
                    .padding()
                }
                .accessibilityIdentifier("schedule-unplaced-events")
            }

            ZStack {
                Color(.systemBackground)

                Group {
                    if let sections {
                        if isPersonalPlan {
                            PersonalPlanTimelineView(
                                events: sections.scheduled, unknownTime: sections.unknownTime,
                                unknownDate: sections.unknownDate
                            )
                            .id(selectedDay)
                        } else if sections.scheduled.isEmpty {
                            emptyDay
                        } else {
                            ScheduleListView(events: sections.scheduled)
                        }
                    } else if let dayIndex {
                        ScheduleTimelineView(
                            days: days, index: dayIndex,
                            layout: festivalData.timeline(for: events, on: days[dayIndex]),
                            selectedDay: $selectedDay, emptyState: emptyDay)
                    } else {
                        emptyDay
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .sheet(isPresented: $isShowingUnplacedEvents) {
            NavigationStack(path: $unplacedNavigationPath) {
                ScheduleListView(events: unplacedEvents).modifier(ScheduleBookmarkUndo(filter: selectedFilter))
                    .navigationTitle("event.time.unplaced")
                    .navigationDestination(for: AppNavigationRoute.self) { route in
                        AppNavigationDestination(
                            route: route, navigate: { unplacedNavigationPath.append($0) })
                    }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("common.done") { isShowingUnplacedEvents = false }
                        }
                    }
            }
        }
    }

    private var emptyDay: ScheduleEmptyDay {
        let day = dayIndex.map { days[$0] }
        let date = day?.calendarDate(in: dataStore.metadata.calendar)
        let dayName = date?
            .formatted(
                Date.VerbatimFormatStyle(
                    format: "\(weekday: .wide)", locale: locale,
                    timeZone: dataStore.metadata.calendar.timeZone, calendar: dataStore.metadata.calendar))
        let filtered = !isPersonalPlan && selectedFilter != .all
        return ScheduleEmptyDay(
            dayName: dayName, hasOtherDays: days.count > 1,
            clearFilters: filtered
                ? { settings.setScheduleFilter(.all, for: dataStore.metadata.identity) } : nil)
    }

    private var filterMenu: some View {
        ScheduleFilterControl(isActive: selectedFilter != .all) {
            Picker(
                "filter.button",
                selection: Binding<ScheduleFilter>(
                    get: { selectedFilter },
                    set: { type in settings.setScheduleFilter(type, for: dataStore.metadata.identity) })
            ) {
                Text("schedule.type.saved").tag(ScheduleFilter.saved)
                if dataStore.supportsAutomaticPlanning {
                    Text("schedule.type.optimal").tag(ScheduleFilter.optimal)
                }
                Text("schedule.type.interesting").tag(ScheduleFilter.interesting)
                Text("schedule.type.all").tag(ScheduleFilter.all)
            }
        }
    }

    private func ensureSelectedDay() {
        guard !days.isEmpty else {
            selectedDay = nil;
            return
        }
        if !days.contains(where: { $0.id == selectedDay }) {
            selectedDay =
                FestivalDays.shared.current(days: days.map(\.date), now: Date.now.timeIntervalSince1970)?.id
                ?? days.first?.id
        }
    }

}

#if DEBUG
struct ScheduleScreen_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        NavigationStack {
            ScheduleScreen().navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewMockEnvironment(suiteName: "ScheduleScreenPreview")
    }
}
#endif
