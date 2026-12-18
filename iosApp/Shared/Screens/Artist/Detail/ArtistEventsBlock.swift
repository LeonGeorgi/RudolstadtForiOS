//
//  ArtistEventsBlock.swift
//  RudolstadtForiOS
//
//  Created by Leon on 25.02.20.
//  Copyright © 2020 Leon Georgi. All rights reserved.
//

import SwiftUI
import RudolstadtCore

private func artistDetailConcertData(_ event: Event, conflicts: [Event], highlighted: Bool)
    -> ArtistDetailConcertData
{
    ArtistDetailConcertData(
        stage: event.stage.localizedName,
        weekday: event.startDate == nil && event.knownDate == nil ? nil : event.shortWeekDay,
        time: event.startDate == nil ? nil : event.timeAsString,
        timeAccessibilityLabel: Text("\(event.shortWeekDay) \(event.timeAsString)"),
        tag: event.tag?.localizedName.uppercased(),
        unknownTime: event.startDate == nil ? event.timeAsString : nil,
        conflicts: conflicts.map {
            String(format: NSLocalizedString("event.intersecting.with", comment: ""), $0.artist.formattedName)
        }, isHighlighted: highlighted)
}

struct ArtistEventsBlock: View {
    let artistEvents: [Event]
    let highlightedEventId: Int?
    let navigate: ((AppNavigationRoute) -> Void)?
    let horizontalHighlightBleed: CGFloat

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        if let first = artistEvents.first {
            let conflicts = festivalData.programDetails
                .conflicts(id: first.artist.artistID, saved: profile.state.saved)
            let conflictsByID = Dictionary(uniqueKeysWithValues: conflicts.map { (Int($0.eventID), $0.events) })
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(artistEvents) { event in
                    row(event, conflicts: conflictsByID[event.id] ?? []).id(event.id)
                }
            }
        }
    }

    private func row(_ event: Event, conflicts: [Event]) -> some View {
        let state = EventContextPreviewState(event: event, profile: profile, friends: friends, settings: settings)
        let destination = route(event)
        return ArtistDetailConcertRow(
            data: artistDetailConcertData(event, conflicts: conflicts, highlighted: highlightedEventId == event.id),
            horizontalHighlightBleed: horizontalHighlightBleed, showsDivider: event.id != artistEvents.last?.id
        ) {
            let profiles = state.friendProfilesWhoSavedEvent
            if !profiles.isEmpty {
                FriendSavedEventBadges(eventID: event.id, profiles: profiles, style: .plainInline)
                    .frame(minWidth: 24, minHeight: 24, alignment: .center)
            }
        } link: { label in
            NavigationLink(value: destination) {
                label.eventContextMenu(event: event, state: state) {
                    ForEach(conflicts) { conflict in
                        Button {
                            navigate?(.artist(for: conflict))
                        } label: {
                            Label(conflict.artist.formattedName, systemImage: "exclamationmark.circle")
                        }
                    }
                }
            }
        } savedControl: {
            EventSavedIcon(event: event, isSaved: profile.isEventSaved(event.id))
        } chevron: { label in
            NavigationLink(value: destination) { label }
        }
    }

    private func route(_ event: Event) -> AppNavigationRoute {
        festivalData.eventDestination(
            event, fallback: .stage(id: event.stage.id, highlightedEventId: event.id),
            alwaysShowDetails: settings.alwaysShowEventDetails)
    }

}

#if DEBUG
struct ArtistEventsBlock_Previews: PreviewProvider {
    @MainActor static var previews: some View {
        let environment = PreviewMockData.makeEnvironment(suiteName: "ArtistEventsBlockPreview")
        let artist = PreviewMockData.featuredArtist
        let artistEvents = environment.festivalData.events.filter { event in event.artist.id == artist.id }

        NavigationStack {
            ScrollView {
                ArtistEventsBlock(
                    artistEvents: artistEvents, highlightedEventId: artistEvents.first?.id, navigate: nil,
                    horizontalHighlightBleed: 16
                )
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
            .background(.red.opacity(0.4))
            .navigationDestination(for: AppNavigationRoute.self) { _ in EmptyView() }
        }
        .previewEnvironment(environment)
    }
}
#endif
