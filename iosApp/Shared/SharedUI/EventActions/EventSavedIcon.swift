//
//  EventSavedIcon.swift
//  RudolstadtForiOS
//
//  Created by Leon Georgi on 11.06.22.
//

import SwiftUI

struct EventSavedIcon: View {
    private let bookmarkAction = EventBookmarkAction()
    let event: Event
    let isSaved: Bool
    var symbolAlignment: Alignment = .center
    var foregroundColor: Color = .primary
    var showsEmptyWhenReadOnly = false

    private func bookmark(animates: Bool = false) -> some View {
        EventSavedControlLabel(
            isSaved: isSaved, symbolAlignment: symbolAlignment,
            foregroundColor: foregroundColor, animatesChanges: animates)
    }

    var body: some View {
        if !bookmarkAction.isEditable {
            if isSaved || showsEmptyWhenReadOnly {
                bookmark()
                    .accessibilityLabel(Text(isSaved ? "event.saved.value.saved" : "event.saved.value.not_saved"))
            }
        } else {
            Button {
                bookmarkAction(event, isSaved)
            } label: {
                bookmark(animates: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                Text(isSaved ? "event.saved.remove" : "event.saved.add")
            )
            .accessibilityValue(
                Text(isSaved ? "event.saved.value.saved" : "event.saved.value.not_saved")
            )
            .accessibilityAddTraits(isSaved ? .isSelected : [])
        }
    }
}

#if DEBUG
struct EventSavedIcon_Previews: PreviewProvider {
    static var previews: some View {
        EventSavedIcon(event: .example, isSaved: false)
            .previewMockEnvironment(suiteName: "EventSavedIconPreview")
    }
}
#endif

extension EnvironmentValues {
    @Entry var scheduleBookmarkContext: ScheduleBookmarkContext?
}

@MainActor
struct EventBookmarkAction: DynamicProperty {
    @EnvironmentObject private var profile: FestivalProfileStore
    @Environment(\.scheduleBookmarkContext) private var schedule

    var isEditable: Bool { profile.userDataPolicy.savedEvents == .editable }

    func callAsFunction(_ event: Event, _ isSaved: Bool) {
        guard isEditable, profile.isEventSaved(event.id) == isSaved else { return }
        if isSaved { schedule?.rememberRemoval(event, in: profile) }
        profile.toggleSavedEvent(event)
    }
}
