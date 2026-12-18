import RudolstadtCore
import SwiftUI

struct SettingsView: View {
    private static let editionOptions = FestivalEditionOptions(
        identities: FestivalEdition.availableEditions.map(\.identity.core))

    @EnvironmentObject var settings: UserSettings
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var notificationPermissionController = NotificationPermissionController.shared

    var useFlames: Binding<Bool> {
        Binding(
            get: { settings.likeIcon == "flame.fill" },
            set: { newValue in settings.likeIcon = newValue ? "flame.fill" : "heart.fill" })
    }

    private var festivalFooterKey: String {
        let edition = settings.festivalEdition
        if edition == .ludwigsburg2026 { return "settings.festival.experimental_footer" }
        if edition.isExperimental { return "settings.festival.experimental_generic_footer" }
        return edition.isArchive
            ? "settings.festival_year.archive_footer" : "settings.festival_year.current_footer"
    }

    private var festivalSelection: Binding<String> {
        Binding(
            get: { settings.festivalEdition.identity.festivalID },
            set: { festivalID in
                let current = settings.festivalEdition.identity
                guard festivalID != current.festivalID,
                    let identity = Self.editionOptions.selectingFestival(
                        festivalID: festivalID, currentEditionID: current.editionID),
                    let edition = FestivalEdition(coreIdentity: identity)
                else { return }
                settings.festivalEdition = edition
            })
    }

    private var festivalSettings: some View {
        let selected = settings.festivalEdition
        let editions = Self.editionOptions.editions(festivalID: selected.identity.festivalID)
            .compactMap(FestivalEdition.init(coreIdentity:))

        return Section {
            Picker("settings.festival", selection: festivalSelection) {
                ForEach(Self.editionOptions.festivals.compactMap(FestivalEdition.init(coreIdentity:))) { festival in
                    Text(verbatim: festival.metadata.name.resolved()).tag(festival.identity.festivalID)
                }
            }
            .pickerStyle(.menu).accessibilityIdentifier("festival-picker")

            if editions.count > 1 {
                Picker("settings.festival_year", selection: $settings.festivalEdition) {
                    ForEach(editions) { edition in
                        Text(verbatim: edition.metadata.editionLabel.resolved()).tag(edition)
                    }
                }
                .pickerStyle(.menu).accessibilityIdentifier("festival-year-picker")
            } else {
                HStack {
                    Text("settings.festival_year")
                    Spacer()
                    Text(verbatim: selected.metadata.editionLabel.resolved()).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("festival-year-value")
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
                            Text(notificationStatusLabel).foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("settings.notifications.footer")
                }

            }

            Section("schedule.title") {
                Toggle("settings.always_show_event_details", isOn: $settings.alwaysShowEventDetails)
                    .accessibilityIdentifier("settings-always-show-event-details")
                Picker("settings.schedule.day_selection", selection: $settings.scheduleDaySelectionStyle) {
                    Text("settings.schedule.day_selection.toolbar").tag(ScheduleDaySelectionStyle.toolbarMenu)
                    Text("settings.schedule.day_selection.tabs").tag(ScheduleDaySelectionStyle.tabs)
                }
                .pickerStyle(.menu).accessibilityIdentifier("settings-schedule-day-selection")
            }

            if dataStore.features.hasSummaries {
                Toggle(isOn: $settings.aiSummaryEnabled) {
                    Label("settings.show_ai_summaries", systemImage: "sparkles")
                }
            }
            Toggle(isOn: useFlames) {
                Label("settings.use_flames", systemImage: settings.likeIcon)
                    .contentTransition(.symbolEffect(.replace)).animation(.default, value: settings.likeIcon)
            }
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link(destination: url) { Label("settings.language", systemImage: "globe") }
            }
        }
        .font(.body).listStyle(.insetGrouped).navigationTitle("settings.title")
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await notificationPermissionController.refreshAuthorizationStatus()
        }
    }

    private var notificationStatusLabel: LocalizedStringKey {
        switch notificationPermissionController.authorizationStatus {
        case .authorized, .provisional, .ephemeral: "settings.notifications.on"
        case .denied: "settings.notifications.off"
        case .notDetermined: "settings.notifications.activate"
        @unknown default: "settings.notifications.open"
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
}

private extension FestivalEdition {
    init?(coreIdentity: RudolstadtCore.FestivalIdentity) {
        let id = FestivalIdentity(festivalID: coreIdentity.festivalID, editionID: coreIdentity.editionID)
        guard let edition = FestivalRegistry.catalog.edition(for: id) else { return nil }
        self = edition
    }
}
