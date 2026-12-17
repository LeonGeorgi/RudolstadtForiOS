//
//  ScheduleListView.swift
//  RudolstadtForiOS
//
//  Created by Leon on 22.02.20.
//  Copyright © 2020 Leon Georgi. All rights reserved.
//

import SwiftUI

struct ScheduleListView: View {
    let events: [Event]

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        let dated = events.filter { $0.knownDate != nil }
        let undated = events.filter { $0.knownDate == nil }
        let dateLabel = dated.allSatisfy { $0.startDate == nil }
            ? dated.first?.knownDate.map { FestivalDateUtilities.format($0, pattern: "EEEE, dd.MM.") }
            : nil
        ScheduleListContent(
            dated: dated, undated: undated, unknownTimeDateLabel: dateLabel,
            isSaved: { profile.isEventSaved($0.id) }
        ) { event in
            eventRow(event)
        }
    }

    private func eventRow(_ event: Event) -> some View {
        NavigationLink(
            value: festivalData.eventDestination(event, alwaysShowDetails: settings.alwaysShowEventDetails)
        ) {
            ScheduleEventCell(
                event: event,
                contextPreviewState: EventContextPreviewState(
                    event: event,
                    profile: profile,
                    friends: friends,
                    settings: settings
                ),
                onToggleSaved: { profile.toggleSavedEvent(event) }
            )
        }
    }
}

struct ScheduleListView_Previews: PreviewProvider {
    static var previews: some View {
        ScheduleListView(events: [Event.example])
            .previewMockEnvironment(suiteName: "ScheduleListViewPreview")
    }
}
