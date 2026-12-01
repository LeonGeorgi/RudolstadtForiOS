import SwiftUI
import RudolstadtCore

struct ArtistEventsBlock: View {
    let artistEvents: [Event]
    let highlightedEventId: Int?
    let currentTipID: String?
    let navigate: ((AppNavigationRoute) -> Void)?
    let horizontalHighlightBleed: CGFloat

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    private func intersectingEventsByArtistEvent(
        _ artistEvents: [Event]
    ) -> [Int: [Event]] {
        Dictionary(
            uniqueKeysWithValues: festivalData.programDetails.conflicts(
                id: artistEvents.first?.artist.artistID ?? 0,
                saved: Set(KotlinCore.ids(profile.savedEvents))
            ).map { (Int($0.eventID), $0.events) })
    }

    var body: some View {
        if !artistEvents.isEmpty {
            eventsContent
        }
    }

    private var eventsContent: some View {
        let intersectionsByEventID = intersectingEventsByArtistEvent(artistEvents)

        let events = Dictionary(uniqueKeysWithValues: artistEvents.map { ($0.id, $0) })
        return ArtistDetailConcertsContent(events: artistEvents.map {
            artistDetailConcertData($0, conflicts: intersectionsByEventID[$0.id] ?? [], highlighted: highlightedEventId == $0.id)
        }, horizontalHighlightBleed: horizontalHighlightBleed) { id in
            if let event = events[id] {
                let profiles = contextState(event).friendProfilesWhoSavedEvent
                if !profiles.isEmpty {
                    FriendSavedEventBadges(eventID: id, profiles: profiles, style: .plainInline)
                        .frame(minWidth: 24, minHeight: 24, alignment: .center)
                }
            }
        } link: { id, label in
            if let event = events[id] {
                NavigationLink(value: route(event)) {
                    ArtistEventInteraction(event: event, intersectingEvents: intersectionsByEventID[id] ?? [],
                        contextPreviewState: contextState(event), onToggleSaved: { profile.toggleSavedEvent(event) }) { label }
                        .environment(\.artistNavigationHandler, navigate)
                }
            }
        } savedControl: { id in
            if let event = events[id] {
                EventSavedIcon(event: event, isSaved: profile.isEventSaved(id), onToggle: { profile.toggleSavedEvent(event) })
            }
        } chevron: { id, label in
            if let event = events[id] { NavigationLink(value: route(event)) { label } }
        }
    }

    private func contextState(_ event: Event) -> EventContextPreviewState {
        EventContextPreviewState(event: event, profile: profile, friends: friends, settings: settings)
    }

    private func route(_ event: Event) -> AppNavigationRoute {
        festivalData.eventDestination(event, fallback: .stage(id: event.stage.id, highlightedEventId: event.id),
                                     alwaysShowDetails: settings.alwaysShowEventDetails)
    }

}

#if DEBUG
struct ArtistEventsBlock_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        let environment = PreviewMockData.makeEnvironment(
            suiteName: "ArtistEventsBlockPreview"
        )
        let artist = PreviewMockData.featuredArtist
        let artistEvents = environment.festivalData.events.filter { event in
            event.artist.id == artist.id
        }

        NavigationStack {
            ScrollView {
                ArtistEventsBlock(
                    artistEvents: artistEvents,
                    highlightedEventId: artistEvents.first?.id,
                    currentTipID: nil,
                    navigate: nil,
                    horizontalHighlightBleed: 16
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(.red.opacity(0.4))
            .navigationDestination(for: AppNavigationRoute.self) { _ in
                EmptyView()
            }
        }
        .previewEnvironment(environment)
    }
}
#endif
