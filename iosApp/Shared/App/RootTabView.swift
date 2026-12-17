import SwiftUI
import UserNotifications
import BackgroundTasks

enum AppTab: CaseIterable, Hashable {
    case map, schedule, artists, friends, more

    fileprivate var label: (title: LocalizedStringKey, icon: String) {
        switch self {
        case .map: ("locations.title", "map.fill")
        case .schedule: ("schedule.title", "calendar")
        case .artists: ("artists.title", "theatermasks.fill")
        case .friends: ("more.friends.title", "person.2.fill")
        case .more: ("more.title", "ellipsis")
        }
    }
}

struct TabNavigation {
    private var selected: AppTab = .schedule
    private var paths: [AppTab: NavigationPath] = [:]

    subscript(tab: AppTab) -> NavigationPath {
        get { paths[tab] ?? NavigationPath() }
        set { paths[tab] = newValue }
    }

    var selection: AppTab {
        get { selected }
        set {
            if selected == newValue { paths[newValue] = nil }
            selected = newValue
        }
    }

    mutating func openFriends() {
        selected = .friends
        paths[.friends] = nil
    }

    mutating func open(_ destination: FestivalDestination) {
        switch destination {
        case .overview:
            selected = .schedule
            return
        case .artist, .event: selected = .artists
        case .place: selected = .map
        case .news, .information: selected = .more
        }
        paths[selected] = NavigationPath([AppNavigationRoute.festival(destination)])
    }
}

struct RootTabView: View {
    private static let notificationPromptDelay: Duration = .seconds(5)

    var refreshOnForeground: () async -> Void = {}
    var pendingFestivalRoute: FestivalRoute? = nil
    var onFestivalRouteHandled: (FestivalRoute) -> Void = { _ in }
    var pendingFriendsLink = false
    var onFriendsLinkHandled: () -> Void = {}

    @EnvironmentObject private var dataStore: DataStore
    @EnvironmentObject var newsStore: NewsStore
    @EnvironmentObject var userSettings: UserSettings
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.colorScheme) private var appColorScheme

    @StateObject private var notificationPermissionController =
        NotificationPermissionController.shared
    @State private var navigation = TabNavigation()
    @State private var newsSheetPath = NavigationPath()
    @State private var isShowingNewsSheet = false
    @State private var retainsNewsAccessoryForPresentedSheet = false
    @State private var isShowingNotificationPrompt = false

    private var isScreenshotMode: Bool {
        ScreenshotRuntime.isEnabled
    }

    private func presentNewsSheet() {
        newsSheetPath = NavigationPath()
        retainsNewsAccessoryForPresentedSheet = true
        isShowingNewsSheet = true
    }

    private var unreadNewsItems: [NewsItem] {
        guard dataStore.hasNews, newsStore.state.phase == .ready else { return [] }
        let read = Set(userSettings.readNews)
        return newsStore.state.items.filter { $0.isInCurrentLanguage && !read.contains($0.id) }
    }

    private var festivalAccentColor: Color {
        dataStore.metadata.presentation.accentColorHex.flatMap { Color(festivalProfileHex: $0) }
            ?? .rudolstadt
    }

    @ViewBuilder
    private var appTabView: some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            TabView(selection: $navigation.selection) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Tab(tab.label.title, systemImage: tab.label.icon, value: tab) {
                        tabContent(tab)
                    }
                }
            }
        } else {
            TabView(selection: $navigation.selection) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    tabContent(tab)
                        .tabItem { Label(tab.label.title, systemImage: tab.label.icon) }
                        .tag(tab)
                }
            }
        }
    }

    private func tabContent(_ tab: AppTab) -> some View {
        let path = $navigation[tab]
        return NavigationStack(path: path) {
            tabRoot(tab, path: path).appDestinations(path: path)
        }
    }

    @ViewBuilder
    private func tabRoot(_ tab: AppTab, path: Binding<NavigationPath>) -> some View {
        switch tab {
        case .map: MapOverview(presentsPlaceSheets: true, navigate: { path.wrappedValue.append($0) })
        case .schedule: ScheduleScreen()
        case .artists: ArtistListView { path.wrappedValue.append($0) }
        case .friends: FriendsView(onAccountChange: { path.wrappedValue = NavigationPath() })
        case .more: MoreView()
        }
    }

    @available(iOS 26.0, *)
    private func newsAccessory(_ items: [NewsItem]) -> some View {
        UnreadNewsAccessory(
            content: items.map {
                UnreadNewsAccessoryContent(title: $0.formattedShortDescription, subtitle: $0.formattedLongDescription)
            },
            foregroundColorScheme: appColorScheme,
            openNews: presentNewsSheet
        )
    }

    @ViewBuilder
    private var tabViewWithNewsAccessory: some View {
        if #available(iOS 26.0, *) {
            let items = unreadNewsItems
            let show = !items.isEmpty || retainsNewsAccessoryForPresentedSheet
            let tabs = appTabView.tabBarMinimizeBehavior(show ? .onScrollDown : .never)
            if #available(iOS 26.1, *) {
                tabs.tabViewBottomAccessory(isEnabled: show) { newsAccessory(items) }
            } else {
                tabs.tabViewBottomAccessory {
                    // Keep the tab hierarchy stable while the accessory changes.
                    if show { newsAccessory(items) }
                }
            }
        } else {
            appTabView
        }
    }

    var body: some View {
        tabViewWithNewsAccessory
        .onAppear {
            if isScreenshotMode { navigation = TabNavigation() }
        }
        .sheet(
            isPresented: $isShowingNewsSheet,
            onDismiss: {
                newsSheetPath = NavigationPath()
                retainsNewsAccessoryForPresentedSheet = false
            }
        ) {
            NavigationStack(path: $newsSheetPath) {
                NewsListView(allowsPullToRefresh: false)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .cancel) { isShowingNewsSheet = false } label: { Image(systemName: "xmark") }
                                .accessibilityLabel("common.close")
                        }
                    }
                    .appDestinations(path: $newsSheetPath)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .task(id: scenePhase) {
            guard scenePhase == .active, !isScreenshotMode, dataStore.hasNews else {
                return
            }

            await notificationPermissionController.refreshAuthorizationStatus()
            guard NotificationPermissionController.shouldPresentPrePrompt(
                authorizationStatus: notificationPermissionController.authorizationStatus,
                promptState: userSettings.notificationPromptState
            ) else {
                return
            }

            try? await Task.sleep(for: Self.notificationPromptDelay)
            guard
                !Task.isCancelled,
                scenePhase == .active,
                !isShowingNewsSheet
            else {
                return
            }
            isShowingNotificationPrompt = true
        }
        .sheet(
            isPresented: $isShowingNotificationPrompt,
            onDismiss: {
                if userSettings.notificationPromptState == .notPresented {
                    userSettings.notificationPromptState = .deferred
                }
            }
        ) {
            NotificationPermissionPromptView(
                activate: activateNewsNotifications,
                defer: deferNewsNotifications
            )
            .tint(festivalAccentColor)
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: pendingFriendsLink, initial: true) { _, pending in
            guard pending else { return }
            navigation.openFriends()
            onFriendsLinkHandled()
        }
        .onChange(of: pendingFestivalRoute, initial: true) { _, route in
            guard let route, route.identity == dataStore.metadata.identity else { return }
            navigation.open(route.destination)
            onFestivalRouteHandled(route)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task {
                    await refreshOnForeground()
                }
            } else if newPhase == .inactive && dataStore.hasNews {
                UNUserNotificationCenter.current().setBadgeCount(unreadNewsItems.count)
                NewsRefresher.scheduleNextBackgroundTask()
            }
        }
        .environment(\.festivalAccentColor, festivalAccentColor)
    }

    private func activateNewsNotifications() {
        isShowingNotificationPrompt = false
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            userSettings.notificationPromptState = .systemPromptRequested
            await notificationPermissionController.requestAuthorization()
            if notificationPermissionController.authorizationStatus == .notDetermined {
                userSettings.notificationPromptState = .deferred
            }
        }
    }

    private func deferNewsNotifications() {
        userSettings.notificationPromptState = .deferred
        isShowingNotificationPrompt = false
    }
}

private extension View {
    func appDestinations(path: Binding<NavigationPath>) -> some View {
        navigationDestination(for: AppNavigationRoute.self) { route in
            AppNavigationDestination(route: route, navigate: { path.wrappedValue.append($0) })
        }
    }
}

private struct UnreadNewsAccessoryContent: Equatable {
    let title: String
    let subtitle: String
}

private struct UnreadNewsAccessoryRotationConfiguration: Equatable {
    let content: [UnreadNewsAccessoryContent]
    let isEnabled: Bool
}

@available(iOS 26.0, *)
private struct UnreadNewsAccessory: View {
    @Environment(\.festivalAccentColor) private var festivalAccentColor
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    @State private var headlineIndex = 0

    private var unreadCount: Int { content.count }
    let content: [UnreadNewsAccessoryContent]
    let foregroundColorScheme: ColorScheme
    let openNews: () -> Void

    private var localizedUnreadCount: String {
        let key = unreadCount == 1
            ? "news.unread.count.one"
            : "news.unread.count.other"
        return String.localizedStringWithFormat(
            NSLocalizedString(key, comment: ""),
            Int64(unreadCount)
        )
    }

    private var accessibilityLabel: String {
        String(
            format: NSLocalizedString(
                "news.unread.accessibility",
                comment: ""
            ),
            localizedUnreadCount
        )
    }

    private var currentContent: UnreadNewsAccessoryContent? {
        guard !content.isEmpty else {
            return nil
        }
        return content[headlineIndex % content.count]
    }

    private var headlineTransition: AnyTransition {
        guard !reduceMotion else {
            return .opacity
        }

        return .asymmetric(
            insertion: .move(edge: .bottom).combined(with: .opacity),
            removal: .move(edge: .top).combined(with: .opacity)
        )
    }

    private var rotationConfiguration: UnreadNewsAccessoryRotationConfiguration {
        UnreadNewsAccessoryRotationConfiguration(
            content: content,
            isEnabled: !reduceMotion && !voiceOverEnabled
        )
    }

    private var primaryTextColor: Color {
        foregroundColorScheme == .light ? .black : .white
    }

    private var secondaryTextColor: Color {
        primaryTextColor.opacity(0.6)
    }

    private var tertiaryTextColor: Color {
        primaryTextColor.opacity(0.3)
    }

    var body: some View {
        Button(action: openNews) {
            accessoryLabel
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text("news.unread.open"))
        .accessibilityIdentifier("unread-news-accessory")
        .task(id: rotationConfiguration) {
            headlineIndex = 0
            guard rotationConfiguration.isEnabled, content.count > 1 else {
                return
            }

            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(6))
                } catch {
                    return
                }

                withAnimation(.easeInOut(duration: 0.4)) {
                    headlineIndex = (headlineIndex + 1) % content.count
                }
            }
        }
    }

    private var accessoryLabel: some View {
        HStack(spacing: 10) {
            Image(systemName: "megaphone.fill")
                .font(.body)
                .foregroundStyle(festivalAccentColor)
                .frame(width: 28, height: 28)
                .overlay(alignment: .topTrailing) {
                    Text("\(unreadCount)")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(.red, in: Capsule())
                        .offset(x: 6, y: -4)
                }

            ZStack(alignment: .leading) {
                if let currentContent {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(currentContent.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(primaryTextColor)
                            .lineLimit(1)

                        if !currentContent.subtitle.isEmpty {
                            Text(currentContent.subtitle)
                                .font(.caption)
                                .foregroundStyle(secondaryTextColor)
                                .lineLimit(1)
                        }
                    }
                    .id(headlineIndex)
                    .transition(headlineTransition)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()

            Spacer(minLength: 8)

            if placement != .inline {
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(tertiaryTextColor)
            }
        }
        .padding(.horizontal, placement == .inline ? 10 : 14)
    }
}

private struct NotificationPermissionPromptView: View {
    @Environment(\.festivalAccentColor) private var festivalAccentColor
    let activate: () -> Void
    let `defer`: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "bell.badge.fill")
                .font(.largeTitle)
                .foregroundStyle(festivalAccentColor)
                .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text("notifications.prompt.title")
                    .font(.title2.bold())
                Text("notifications.prompt.message")
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)

            Button("notifications.prompt.activate", action: activate)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

            Button("notifications.prompt.later", action: `defer`)
        }
        .padding(24)
    }
}

#if DEBUG
struct RootTabView_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        RootTabView()
            .previewMockEnvironment(suiteName: "RootTabViewPreview")
    }
}
#endif
