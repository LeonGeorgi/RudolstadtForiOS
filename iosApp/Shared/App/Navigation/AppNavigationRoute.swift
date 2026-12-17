import SwiftUI

enum FriendsTogetherListKind: Hashable {
    case recommendations
}

enum FriendProfileSection: String, Hashable {
    case shared, discoveries, saved, ratings
}

enum AppNavigationRoute: Hashable {
    case festival(FestivalDestination)
    case personalPlan(selectedDay: String?)
    case programDiscovery(tagID: String?)
    case artistWorldMap
    case artistCountry(code: String)
    case artist(id: Int, highlightedEventId: Int?, imageTransition: ArtistImageTransition? = nil)
    case stage(id: FestivalPlaceID, highlightedEventId: Int?)
    case sharedFestivalProfile(profile: SharedFestivalProfile, section: FriendProfileSection? = nil)
    case newsList
    case news(id: Int)
    case about
    case donation
    case settings
    case syncStatus
    case friends
    #if os(iOS)
    case firebaseAllFriends
    case firebaseFriend(uid: String, section: FriendProfileSection? = nil)
    #endif
    case friendsTogether(kind: FriendsTogetherListKind)
}

extension AppNavigationRoute {
    static func artist(for event: Event) -> Self {
        .artist(id: event.artist.id, highlightedEventId: event.id)
    }
}

extension FestivalData {
    func eventDestination(
        _ event: Event, fallback: AppNavigationRoute? = nil, alwaysShowDetails: Bool = false
    ) -> AppNavigationRoute {
        if features.eventDetails.isSupported || alwaysShowDetails { return .festival(.event(event.id)) }
        return fallback ?? .artist(for: event)
    }
}

struct AppNavigationDestination: View {
    let route: AppNavigationRoute
    var navigate: ((AppNavigationRoute) -> Void)? = nil

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject private var newsStore: NewsStore
    #if os(iOS)
    @Environment(\.firebaseAccountProfile) private var accountProfile
    #endif

    var body: some View {
        switch route {
        case .festival(let destination):
            festivalDestination(destination)
        case .personalPlan(let selectedDay):
            ScheduleScreen(isPersonalPlan: true, selectedDay: selectedDay)
        case .programDiscovery(let tagID):
            ProgramDiscoveryView(tagID: tagID)
        case .artistWorldMap:
            artistWorldMapDestination()
        case .artistCountry(let code):
            ArtistCountryListRouteView(countryCode: code)
        case .artist(let id, let highlightedEventId, let imageTransition):
            artistDestination(
                id: id,
                highlightedEventId: highlightedEventId,
                imageTransition: imageTransition
            )
        case .stage(let id, let highlightedEventId):
            stageDestination(id: id, highlightedEventId: highlightedEventId)
        case .sharedFestivalProfile(let profile, let section):
            SharedFestivalProfileDetailView(profile: profile, section: section)
        case .newsList:
            NewsListView().task { await newsStore.refreshNewsIfNecessary() }
        case .news(let id):
            NewsNavigationDestination(target: .listItem(id), navigate: navigate)
        case .about:
            AboutView()
        case .donation:
            DonationView()
        case .settings:
            SettingsView()
        case .syncStatus:
            SyncStatusView()
        case .friends:
            FriendsView()
        #if os(iOS)
        case .firebaseAllFriends:
            if let store = accountProfile?.firebaseFriends {
                FirebaseAuthenticationGate(store: store) {
                    FirebaseAllFriendsList(store: store)
                }
            }
        case .firebaseFriend(let uid, let section):
            if let store = accountProfile?.firebaseFriends {
                FirebaseAuthenticationGate(store: store) {
                    LiveFirebaseFriendDetail(uid: uid, section: section)
                }
            }
        #endif
        case .friendsTogether(let kind):
            FriendsTogetherListView(kind: kind)
        }
    }

    @ViewBuilder
    private func festivalDestination(_ destination: FestivalDestination) -> some View {
        switch destination {
        case .overview: Text("schedule.title")
        case .artist(let id, let eventID):
            let link = ArtistShareLink(year: festivalData.festivalYear, artistID: id, eventID: eventID)
            artistDestination(
                id: id, highlightedEventId: link.selectedEventID(in: festivalData.events),
                scrollToHighlightedEvent: true)
        case .event(let id):
            if let event = festivalData.events.first(where: { $0.id == id }) {
                if festivalData.features.eventDetails.isSupported || settings.alwaysShowEventDetails {
                    ProgramEventDetailView(
                        event: event,
                        editorialContent: festivalData.features.eventDetails.value?.details(id: Int64(id)))
                } else {
                    artistDestination(id: event.artist.id, highlightedEventId: id)
                }
            } else { Text("events.loading") }
        case .place(let id):
            stageDestination(id: id, highlightedEventId: nil)
        case .information(let id):
            if let page = festivalData.features.information.first(where: { $0.id == id }) { FestivalInformationView(page: page) }
            else { Text("site_plan.unavailable") }
        case .news(let id): NewsNavigationDestination(target: .festivalLink(id), navigate: navigate)
        }
    }

    @ViewBuilder
    private func artistWorldMapDestination() -> some View {
        ArtistMapScreenView(
            artists: festivalData.artists.filter { artist in
                !artist.hiddenFromArtistList
            },
            navigationTitleKey: "artists.title",
            navigate: navigate
        )
    }

    @ViewBuilder
    private func artistDestination(
        id: Int,
        highlightedEventId: Int?,
        imageTransition: ArtistImageTransition? = nil,
        scrollToHighlightedEvent: Bool = false
    ) -> some View {
        if let artist = festivalData.artists.first(where: { $0.id == id }) {
            ArtistDetailView(
                artist: artist,
                highlightedEventId: highlightedEventId,
                scrollToHighlightedEvent: scrollToHighlightedEvent,
                navigate: navigate
            )
            .artistImageNavigationTransition(imageTransition)
        } else {
            Text("artists.none-found")
        }
    }

    @ViewBuilder
    private func stageDestination(id: FestivalPlaceID, highlightedEventId: Int?) -> some View {
        if let stage = festivalData.stages.first(where: { $0.id == id }) {
            StageDetailView(stage: stage, highlightedEventId: highlightedEventId, navigate: navigate)
        } else {
            Text("locations.empty")
        }
    }
}

private struct NewsNavigationDestination: View {
    let target: NewsTarget
    let navigate: ((AppNavigationRoute) -> Void)?

    @EnvironmentObject private var newsStore: NewsStore
    @State private var hasRefreshed = false

    var body: some View {
        content.task(id: target) {
            hasRefreshed = false
            await newsStore.refreshNewsIfNecessary()
            if !Task.isCancelled { hasRefreshed = true }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch newsStore.destination(for: target, hasRefreshed: hasRefreshed) {
        case .item(let item):
            NewsItemDetailView(newsItem: item, navigate: navigate)
        case .loading:
            ProgressView()
        case .list:
            NewsListView(openingNotice: "news.notification.unavailable")
        case .unavailable:
            Text("news.notification.unavailable")
        }
    }
}
