//
//  ScheduleContentView.swift
//  RudolstadtForiOS
//
//  Created by Leon on 22.02.20.
//  Copyright © 2020 Leon Georgi. All rights reserved.
//

import RudolstadtCore
import SwiftUI

struct ScheduleContentView: View {

    @State private var isShowingUnplacedEvents = false
    @State private var unplacedNavigationPath = [AppNavigationRoute]()

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let events: [Event]
    let displayMode: ScheduleDisplayMode
    @Binding var selectedDay: String?
    var showsPlanTransitions = false
    let filter: ScheduleFilter
    let emptyState: ScheduleEmptyDay

    var body: some View {
        let timeline = !showsPlanTransitions && !dynamicTypeSize.isAccessibilitySize && displayMode == .timeline
        let sections = timeline ? nil : ProgramSchedule.shared.sections(
            events: events, dayNumber: nil, dayID: selectedDay)
        let unplacedEvents: [Event] = showsPlanTransitions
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
                        if showsPlanTransitions {
                            PersonalPlanTimelineView(
                                events: sections.scheduled, unknownTime: sections.unknownTime,
                                unknownDate: sections.unknownDate
                            )
                            .id(selectedDay)
                        } else if sections.scheduled.isEmpty {
                            emptyState
                        } else {
                            ScheduleListView(events: sections.scheduled)
                        }
                    } else {
                        ScheduleTimelineView(
                            events: events, selectedDay: $selectedDay, emptyState: emptyState)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .sheet(isPresented: $isShowingUnplacedEvents) {
            NavigationStack(path: $unplacedNavigationPath) {
                ScheduleListView(events: unplacedEvents).modifier(ScheduleBookmarkUndo(filter: filter))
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
}

struct ScheduleContentView_Previews: PreviewProvider {
    static var previews: some View { ScheduleScreen().environmentObject(DataStore()) }
}
