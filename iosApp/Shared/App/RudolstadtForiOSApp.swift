//
//  RudolstadtForiOSApp.swift
//  Shared
//
//  Created by Leon Georgi on 11.04.22.
//

import BackgroundTasks
import SwiftUI
#if os(iOS)
import GoogleSignIn
import Nuke
#endif

@MainActor @main struct RudolstadtForiOSApp: App {
    private let services: AppServices

    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppNotificationDelegate.self) private var notificationDelegate
    #endif

    init() {
        #if os(iOS)
        ImageCache.shared.costLimit = 48 * 1024 * 1024
        // Let a screen-width detail image use more than the default 10% per entry.
        ImageCache.shared.entryCostLimit = 0.2
        #endif
        services = AppServices()
        AppLog.app.info("App initialized for festival year \(DataStore.year)")
    }

    var body: some Scene {
        WindowGroup {
            FestivalRootView(services: services).environmentObject(services.userSettings)
                .preferredColorScheme(ScreenshotAppearance.colorScheme)
        }
        .backgroundTask(.appRefresh("updateNews")) {
            AppLog.news.info("Background news refresh task started")
            NewsService.scheduleNextBackgroundTask()
            await services.newsService.refreshNewsInBackground()
            AppLog.news.info("Finished background news refresh task")
        }
    }
}

private struct FestivalRootView: View {
    let services: AppServices
    @EnvironmentObject private var settings: UserSettings
    @ObservedObject private var newsNavigation = NewsNotificationNavigationController.shared

    // Keep incoming links while the data gate is loading or showing a retry.
    @State private var pendingFestivalRoute: FestivalRoute?
    @State private var pendingFriendsLink = false

    private var edition: FestivalEdition { settings.festivalEdition }

    var body: some View {
        FestivalDataGate {
            RootTabView(
                refreshOnForeground: services.refreshOnForeground, pendingFestivalRoute: pendingFestivalRoute,
                onFestivalRouteHandled: { route in
                    if pendingFestivalRoute == route { pendingFestivalRoute = nil }
                    newsNavigation.clearRequestedRoute(route)
                }, pendingFriendsLink: pendingFriendsLink,
                onFriendsLinkHandled: { pendingFriendsLink = false })
        }
        .appEnvironment(services, edition: edition).id(edition)
        #if os(iOS)
        .onChange(of: edition, initial: true) { _, edition in services.selectFriendsEdition(edition) }
        #endif
        .onChange(of: newsNavigation.requestedRoute, initial: true) { _, route in
            guard let route, let edition = FestivalRegistry.catalog.edition(for: route.identity) else {
                return
            }
            settings.festivalEdition = edition
            pendingFestivalRoute = route
        }
        .onOpenURL { url in receiveArtistLink(url) }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL { receiveArtistLink(url) }
        }
    }

    private func receiveArtistLink(_ url: URL) {
        #if os(iOS)
        if FirebaseFriendsRuntime.isEnabled, GIDSignIn.sharedInstance.handle(url) { return }
        if FirebaseFriendsRuntime.isEnabled, services.festivalProfileStore.firebaseFriends.receive(url) {
            if !edition.supportsFirebaseFriends { settings.festivalEdition = .current }
            pendingFriendsLink = true
            return
        }
        #endif
        for edition in FestivalEdition.availableEditions {
            if let destination = edition.publicLinks?.destination(for: url) {
                settings.festivalEdition = edition
                pendingFestivalRoute = FestivalRoute(
                    identity: edition.identity, destination: destination)
                return
            }
        }
    }
}
