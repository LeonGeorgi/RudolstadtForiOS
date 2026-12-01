import Nuke
import RudolstadtCore
import SwiftUI

private enum SettingsFeatureFlags {
    static let showsCacheManagementActions = false
}

struct SettingsView: View {
    private static let editionOptions = FestivalEditionOptions(
        identities: FestivalEdition.availableEditions.map(\.identity.core))

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var notificationPermissionController =
        NotificationPermissionController.shared
    @State private var isShowingClearCacheAlert = false
    @State private var isClearingCache = false
    @State private var isShowingCacheClearedAlert = false
    @State private var isShowingDeleteFestivalDataAlert = false
    @State private var isShowingFestivalDataDeletedAlert = false
    @State private var isShowingFestivalDataDeleteFailedAlert = false

    var useFlames: Binding<Bool> {
        Binding(
            get: { settings.likeIcon == "flame.fill" },
            set: { newValue in
                settings.likeIcon = newValue ? "flame.fill" : "heart.fill"
            }
        )
    }

    private var festivalFooterKey: String {
        let edition = settings.festivalEdition
        if edition == .ludwigsburg2026 { return "settings.festival.experimental_footer" }
        if edition.isExperimental { return "settings.festival.experimental_generic_footer" }
        return edition.isArchive
            ? "settings.festival_year.archive_footer"
            : "settings.festival_year.current_footer"
    }

    private var festivalSelection: Binding<String> {
        Binding(
            get: { settings.festivalEdition.identity.festivalID },
            set: { festivalID in
                let current = settings.festivalEdition.identity
                guard festivalID != current.festivalID,
                    let edition = Self.editionOptions.selectingFestival(
                        festivalID: festivalID, currentEditionID: current.editionID)
                else { return }
                settings.festivalEdition = FestivalEdition(coreIdentity: edition)
            }
        )
    }

    private var festivalSettings: some View {
        let selected = settings.festivalEdition
        let editions = Self.editionOptions.editions(festivalID: selected.identity.festivalID)
            .map(FestivalEdition.init(coreIdentity:))

        return Section {
            Picker("settings.festival", selection: festivalSelection) {
                ForEach(Self.editionOptions.festivals.map(FestivalEdition.init(coreIdentity:))) { festival in
                    Text(verbatim: festival.metadata.name.resolved()).tag(festival.identity.festivalID)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("festival-picker")

            if editions.count > 1 {
                Picker("settings.festival_year", selection: $settings.festivalEdition) {
                    ForEach(editions) { edition in
                        Text(verbatim: edition.metadata.editionLabel.resolved()).tag(edition)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("festival-year-picker")
            } else {
                HStack {
                    Text("settings.festival_year")
                    Spacer()
                    Text(verbatim: selected.metadata.editionLabel.resolved())
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("festival-year-value")
            }
        } footer: {
            if let message = selected.metadata.notices.first?.message {
                Text(message.resolved())
            } else {
                Text(LocalizedStringKey(festivalFooterKey))
            }
        }
    }

    var body: some View {
        List {
            festivalSettings

            if dataStore.hasNews {
                Section {
                    Button(action: handleNotificationSettingsAction) {
                        HStack {
                            Label("settings.notifications", systemImage: "bell.badge")
                            Spacer()
                            Text(notificationStatusLabel)
                                .foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("settings.notifications.footer")
                }

            }

            Section("schedule.title") {
                Toggle("settings.always_show_event_details", isOn: $settings.alwaysShowEventDetails)
                    .accessibilityIdentifier("settings-always-show-event-details")
                Picker(
                    "settings.schedule.day_selection", selection: $settings.scheduleDaySelectionStyle
                ) {
                    Text("settings.schedule.day_selection.toolbar")
                        .tag(ScheduleDaySelectionStyle.toolbarMenu)
                    Text("settings.schedule.day_selection.tabs")
                        .tag(ScheduleDaySelectionStyle.tabs)
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("settings-schedule-day-selection")
            }

            if dataStore.features.summaries.isSupported {
                Toggle(isOn: $settings.aiSummaryEnabled) {
                    Label("settings.show_ai_summaries", systemImage: "sparkles")
                }
            }
            Toggle(isOn: useFlames) {
                Label("settings.use_flames", systemImage: settings.likeIcon)
                    .contentTransition(.symbolEffect(.replace))
                    .animation(.default, value: settings.likeIcon)
            }
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link(destination: url) {
                    Label("settings.language", systemImage: "globe")
                }
            }
            if SettingsFeatureFlags.showsCacheManagementActions && dataStore.adapter.loadingStrategy == .refreshable {
                Button(role: .destructive) {
                    isShowingClearCacheAlert = true
                } label: {
                    Label("settings.clear_cache.button", systemImage: "trash")
                }
                .disabled(isClearingCache)

                Button(role: .destructive) {
                    isShowingDeleteFestivalDataAlert = true
                } label: {
                    Label(
                        "settings.delete_festival_data.button",
                        systemImage: "externaldrive.badge.xmark"
                    )
                }
            }

        }
        .font(.body)
        .listStyle(.insetGrouped)
        .navigationTitle("settings.title")
        .task(id: scenePhase) {
            guard scenePhase == .active else {
                return
            }
            await notificationPermissionController.refreshAuthorizationStatus()
        }
        .alert("settings.clear_cache.title", isPresented: $isShowingClearCacheAlert) {
            Button("settings.clear_cache.cancel", role: .cancel) {}
            Button("settings.clear_cache.confirm", role: .destructive) {
                clearCachedData()
            }
        } message: {
            Text("settings.clear_cache.message")
        }
        .alert("settings.clear_cache.done_title", isPresented: $isShowingCacheClearedAlert) {
            Button("settings.clear_cache.ok", role: .cancel) {}
        } message: {
            Text("settings.clear_cache.done_message")
        }
        .alert(
            "settings.delete_festival_data.title",
            isPresented: $isShowingDeleteFestivalDataAlert
        ) {
            Button("settings.delete_festival_data.cancel", role: .cancel) {}
            Button("settings.delete_festival_data.confirm", role: .destructive) {
                deleteFestivalData()
            }
        } message: {
            Text("settings.delete_festival_data.message")
        }
        .alert(
            "settings.delete_festival_data.done_title",
            isPresented: $isShowingFestivalDataDeletedAlert
        ) {
            Button("settings.delete_festival_data.ok", role: .cancel) {}
        } message: {
            Text("settings.delete_festival_data.done_message")
        }
        .alert(
            "settings.delete_festival_data.failed_title",
            isPresented: $isShowingFestivalDataDeleteFailedAlert
        ) {
            Button("settings.delete_festival_data.ok", role: .cancel) {}
        } message: {
            Text("settings.delete_festival_data.failed_message")
        }

    }

    private var notificationStatusLabel: LocalizedStringKey {
        switch notificationPermissionController.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            "settings.notifications.on"
        case .denied:
            "settings.notifications.off"
        case .notDetermined:
            "settings.notifications.activate"
        @unknown default:
            "settings.notifications.open"
        }
    }

    private func handleNotificationSettingsAction() {
        if notificationPermissionController.authorizationStatus == .notDetermined {
            settings.notificationPromptState = .systemPromptRequested
            Task {
                await notificationPermissionController.requestAuthorization()
                if notificationPermissionController.authorizationStatus == .notDetermined {
                    settings.notificationPromptState = .deferred
                }
            }
        } else if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private func clearCachedData() {
        isClearingCache = true

        URLCache.shared.removeAllCachedResponses()
        Nuke.DataLoader.sharedUrlCache.removeAllCachedResponses()
        ImagePipeline.shared.cache.removeAll(caches: [.all])
        ImageCache.shared.removeAll()

        Task { @MainActor in
            isClearingCache = false
            isShowingCacheClearedAlert = true
        }
    }

    private func deleteFestivalData() {
        Task {
        if await dataStore.deleteCachedFestivalData() {
            isShowingFestivalDataDeletedAlert = true
        } else {
            isShowingFestivalDataDeleteFailedAlert = true
        }
        }
    }
}

private extension FestivalEdition {
    init(coreIdentity: RudolstadtCore.FestivalIdentity) {
        self.init(identity: FestivalIdentity(festivalID: coreIdentity.festivalID, editionID: coreIdentity.editionID))
    }
}
