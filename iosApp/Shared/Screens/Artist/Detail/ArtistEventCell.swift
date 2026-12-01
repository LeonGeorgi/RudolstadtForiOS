//
//  ArtistConcertItem.swift
//  RudolstadtForiOS
//
//  Created by Leon on 25.02.20.
//  Copyright © 2020 Leon Georgi. All rights reserved.
//

import SwiftUI

private struct ArtistNavigationHandlerKey: EnvironmentKey {
    static let defaultValue: ((AppNavigationRoute) -> Void)? = nil
}

extension EnvironmentValues {
    var artistNavigationHandler: ((AppNavigationRoute) -> Void)? {
        get { self[ArtistNavigationHandlerKey.self] }
        set { self[ArtistNavigationHandlerKey.self] = newValue }
    }
}

func artistDetailConcertData(_ event: Event, conflicts: [Event], highlighted: Bool = false) -> ArtistDetailConcertData {
    ArtistDetailConcertData(id: event.id, stage: event.stage.localizedName,
        weekday: event.startDate == nil && event.knownDate == nil ? nil : event.shortWeekDay,
        time: event.startDate == nil ? nil : event.timeAsString,
        timeAccessibilityLabel: Text("\(event.shortWeekDay) \(event.timeAsString)"),
        tag: event.tag?.localizedName.uppercased(), unknownTime: event.startDate == nil ? event.timeAsString : nil,
        conflicts: conflicts.map {
            String(format: NSLocalizedString("event.intersecting.with", comment: ""), $0.artist.formattedName)
        }, isHighlighted: highlighted)
}

/// App-owned context menus and navigation decorate the shared event label.
struct ArtistEventInteraction<Content: View>: View {
    let event: Event
    let intersectingEvents: [Event]
    let contextPreviewState: EventContextPreviewState
    let onToggleSaved: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.artistNavigationHandler) private var navigate

    var body: some View {
        content()
            .eventContextMenu(event: event, state: contextPreviewState, onToggleSaved: onToggleSaved) {
                ForEach(intersectingEvents) { intersectingEvent in
                    Button {
                        navigate?(
                            .artist(
                                id: intersectingEvent.artist.id,
                                highlightedEventId: event.id
                            )
                        )
                    } label: {
                        Label(intersectingEvent.artist.formattedName, systemImage: "exclamationmark.circle")
                    }
                }
            }
    }

}

struct ArtistEventCell: View {
    let event: Event
    let intersectingEvents: [Event]
    let contextPreviewState: EventContextPreviewState
    var showsTrailingAccessories = true
    var timeBadgeSize: CGFloat = 52
    let onToggleSaved: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ArtistEventInteraction(event: event, intersectingEvents: intersectingEvents,
            contextPreviewState: contextPreviewState, onToggleSaved: onToggleSaved) {
            ArtistDetailConcertLabel(data: artistDetailConcertData(event, conflicts: intersectingEvents),
                                     timeBadgeSize: timeBadgeSize) {
                if showsTrailingAccessories {
                    Group {
                        EventAccessories(event: event, state: contextPreviewState, style: .withoutRating,
                                         onToggleSaved: onToggleSaved)
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary.opacity(0.75))
                    }
                    .dynamicTypeSize(dynamicTypeSize.isAccessibilitySize ? .accessibility1 : dynamicTypeSize)
                } else if !contextPreviewState.friendProfilesWhoSavedEvent.isEmpty {
                    FriendSavedEventBadges(eventID: event.id, profiles: contextPreviewState.friendProfilesWhoSavedEvent,
                                          style: .plainInline).frame(minWidth: 24, minHeight: 24, alignment: .center)
                }
            }
        }
    }
}

struct ArtistEventCell_Previews: PreviewProvider {
    static var previews: some View {
        ArtistEventCell(
            event: .example,
            intersectingEvents: [],
            contextPreviewState: EventContextPreviewState(
                isSaved: false,
                artistRating: 0,
                artistIconName: nil,
                friendProfilesWhoSavedEvent: [],
                artistNote: nil,
                isArtistSummaryEnabled: true
            ),
            onToggleSaved: {}
        )
    }
}
