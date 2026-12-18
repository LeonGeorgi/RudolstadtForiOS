import SwiftUI
#if os(macOS)
import AppKit
#endif

struct FestivalShareButton: View {
    let url: URL
    let subject: String
    let title: LocalizedStringKey

    var body: some View {
        if #available(macOS 13.0, *) {
            ShareLink(item: url, subject: Text(subject)) { Label(title, systemImage: "square.and.arrow.up") }
        } else {
            #if os(macOS)
            Menu {
                ForEach(NSSharingService.sharingServices(forItems: [url]), id: \.self) { service in
                    Button(service.title) { service.perform(withItems: [url]) }
                }
            } label: {
                Label(title, systemImage: "square.and.arrow.up")
            }
            #endif
        }
    }
}

struct EventContext {
    let event: Event
    let destination: AppNavigationRoute
    let isSaved: Bool
    let artistRating: Int
    let artistIconName: String?
    let friendProfilesWhoSavedEvent: [SharedFestivalProfile]
    let artistNote: String?
    let isArtistSummaryEnabled: Bool
    var likeIconName = "heart.fill"
}

@MainActor struct EventContextReader: DynamicProperty {
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings

    func callAsFunction(_ event: Event, fallback: AppNavigationRoute? = nil) -> EventContext {
        EventContext(
            event: event,
            destination: festivalData.eventDestination(
                event, fallback: fallback, alwaysShowDetails: settings.alwaysShowEventDetails),
            isSaved: profile.isEventSaved(event.id), artistRating: profile.rating(for: event.artist.id),
            artistIconName: profile.iconName(forArtistID: event.artist.id),
            friendProfilesWhoSavedEvent: friends.friendProfilesSavingEvent(event.id),
            artistNote: profile.noteText(for: event.artist),
            isArtistSummaryEnabled: settings.aiSummaryEnabled, likeIconName: settings.likeIcon)
    }
}

private struct EventContextMenu<AdditionalActions: View>: ViewModifier {
    @Environment(\.festivalEdition) private var edition
    let context: EventContext
    let additionalActions: () -> AdditionalActions

    func body(content: Content) -> some View {
        let event = context.event
        content.contextMenu {
            additionalActions()
            SaveEventButton(event: event, isSaved: context.isSaved)
            if let url = edition.publicLinks?
                .url(for: .artist(event.artist.id, highlightedEventID: event.id))
            {
                FestivalShareButton(url: url, subject: event.artist.formattedName, title: "event.share")
            }
        } preview: {
            EventContextPreview(context: context)
        }
    }
}

extension View {
    func eventContextMenu<AdditionalActions: View>(
        _ context: EventContext,
        @ViewBuilder additionalActions: @escaping () -> AdditionalActions = { EmptyView() }
    ) -> some View {
        modifier(EventContextMenu(context: context, additionalActions: additionalActions))
    }
}
