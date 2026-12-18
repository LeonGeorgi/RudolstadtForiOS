import Combine
import Foundation
import RudolstadtCore
import SwiftUI

enum ScheduleDisplayMode: Int {
    case timeline = 0
    case list = 1
}

enum FestivalMapStyle: String, CaseIterable, Identifiable {
    case standard
    case satellite
    case hybrid

    var id: Self { self }

    var titleKey: LocalizedStringKey {
        switch self {
        case .standard: return "map.type.standard"
        case .satellite: return "map.type.satellite"
        case .hybrid: return "map.type.hybrid"
        }
    }
}

enum ScheduleDaySelectionStyle: Int {
    case toolbarMenu = 0
    case tabs = 1
}

enum NotificationPromptState: Int {
    case notPresented
    case deferred
    case systemPromptRequested
}

@propertyWrapper struct UserDefault<T> {
    let key: String
    let read: (Any?) -> T
    let storedValue: (T) -> Any

    init(key: String, defaultValue: T) {
        self.key = key
        read = { $0 as? T ?? defaultValue }
        storedValue = { $0 }
    }

    init(key: String, enumDefault: T) where T: RawRepresentable {
        self.key = key
        read = { ($0 as? T.RawValue).flatMap(T.init(rawValue:)) ?? enumDefault }
        storedValue = { $0.rawValue }
    }

    @available(*, unavailable, message: "Use this property wrapper only on UserSettings.")
    var wrappedValue: T {
        get { fatalError("wrappedValue is unavailable") }
        set { fatalError("wrappedValue is unavailable") }
    }

    @MainActor
    static subscript<EnclosingSelf: UserSettings>(_enclosingInstance instance: EnclosingSelf,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<EnclosingSelf, T>,
        storage storageKeyPath: ReferenceWritableKeyPath<EnclosingSelf, UserDefault<T>>
    ) -> T {
        get {
            let wrapper = instance[keyPath: storageKeyPath]
            return wrapper.read(instance.userDefaults.object(forKey: wrapper.key))
        }
        set {
            let wrapper = instance[keyPath: storageKeyPath]
            instance.objectWillChange.send()
            instance.userDefaults.set(wrapper.storedValue(newValue), forKey: wrapper.key)
        }
    }
}

@MainActor final class UserSettings: ObservableObject {
    nonisolated let objectWillChange = ObservableObjectPublisher()

    let userDefaults: UserDefaults

    @UserDefault(key: "festival/selectedYear/v1", defaultValue: FestivalConfiguration.year) private
        var selectedFestivalYear: Int

    @UserDefault(key: "festival/selectedEdition/v1", defaultValue: "") private var selectedFestivalEditionID:
        String

    @UserDefault(key: "festival/selectedIdentity/v2", defaultValue: Data()) private
        var selectedFestivalIdentity: Data

    private lazy var selectedEdition: FestivalEdition = {
        if let id = try? JSONDecoder().decode(FestivalIdentity.self, from: selectedFestivalIdentity),
            let edition = FestivalRegistry.catalog.edition(for: id)
        { return edition }
        if !selectedFestivalEditionID.isEmpty {
            return FestivalEdition(id: selectedFestivalEditionID) ?? .current
        }
        guard userDefaults.object(forKey: "festival/selectedYear/v1") != nil else { return .current }
        return FestivalEdition(year: selectedFestivalYear) ?? .current
    }()
    var festivalEdition: FestivalEdition {
        get { selectedEdition }
        set {
            selectedEdition = FestivalEdition.availableEditions.contains(newValue) ? newValue : .current
            do {
                selectedFestivalIdentity = try JSONEncoder().encode(newValue.identity)
                selectedFestivalEditionID = newValue.legacySelectionID
            } catch { AppLog.app.error("Cannot persist festival selection: \(error.localizedDescription)") }
        }
    }

    let newsHistory = NewsHistoryViewModel()
    private let historySubscription: StateSubscription

    var readNews: [Int] {
        get { newsHistory.current.read.map(\.intValue) }
        set { newsHistory.setRead(ids: KotlinCore.ids(newValue)) }
    }
    var oldNews: [Int] {
        get { newsHistory.current.known.map(\.intValue) }
        set { newsHistory.setKnown(ids: KotlinCore.ids(newValue)) }
    }
    var newsBaselineInitialized: Bool {
        get { newsHistory.current.initialized }
        set { newsHistory.setInitialized(value: newValue) }
    }

    @UserDefault(key: "notifications/newsPrompt/v1", enumDefault: .notPresented) var notificationPromptState:
        NotificationPromptState

    @UserDefault(key: "view/schedule/viewtype", enumDefault: .timeline) var scheduleDisplayMode:
        ScheduleDisplayMode

    @UserDefault(key: "view/event/always-show-details/v1", defaultValue: false) var alwaysShowEventDetails:
        Bool

    @UserDefault(key: "view/schedule/day-selection/v1", enumDefault: .toolbarMenu)
    var scheduleDaySelectionStyle: ScheduleDaySelectionStyle

    @UserDefault(key: "view/map/style/v1", enumDefault: .standard) var mapStyle: FestivalMapStyle

    @UserDefault(key: "view/artist/viewtype/v2", enumDefault: .grid) var artistPresentationMode:
        ArtistPresentationMode

    @UserDefault(key: "view/artist/grid-columns/v1", enumDefault: .comfortable) var artistGridDensity:
        ArtistGridDensity

    var artistOverviewLayout: ArtistOverviewLayout {
        get {
            artistPresentationMode == .list
                ? .list : (artistGridDensity == .comfortable ? .comfortableGrid : .compactGrid)
        }
        set {
            switch newValue {
            case .list: artistPresentationMode = .list
            case .comfortableGrid:
                artistGridDensity = .comfortable;
                artistPresentationMode = .grid
            case .compactGrid:
                artistGridDensity = .compact;
                artistPresentationMode = .grid
            }
        }
    }

    @UserDefault(key: "view/artist/ai-summary/v3", defaultValue: true) var aiSummaryEnabled: Bool

    @UserDefault(key: "view/artist/likeIcon", defaultValue: "heart.fill") var likeIcon: String

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        newsHistory.restore(
            read: KotlinCore.ids(userDefaults.array(forKey: "\(DataStore.year)/readNews") as? [Int] ?? []),
            known: KotlinCore.ids(userDefaults.array(forKey: "\(DataStore.year)/oldNews") as? [Int] ?? []),
            initialized: userDefaults.bool(forKey: "\(DataStore.year)/newsBaselineInitialized"))
        historySubscription = newsHistory.observe { [weak objectWillChange] history in
            objectWillChange?.send()
            userDefaults.set(history.read.map(\.intValue), forKey: "\(DataStore.year)/readNews")
            userDefaults.set(history.known.map(\.intValue), forKey: "\(DataStore.year)/oldNews")
            userDefaults.set(history.initialized, forKey: "\(DataStore.year)/newsBaselineInitialized")
        }
    }

    deinit { historySubscription.cancel() }

    func toggleScheduleDisplayMode() {
        scheduleDisplayMode = scheduleDisplayMode == .timeline ? .list : .timeline
    }

    func markNewsAsRead(_ newsItem: NewsItem) { markNewsAsRead([newsItem]) }
    func markNewsAsRead(_ newsItems: [NewsItem]) {
        newsHistory.markRead(ids: KotlinCore.ids(newsItems.map(\.id)))
    }
    func toggleReadState(for newsItem: NewsItem) {
        newsHistory.toggleRead(id: newsItem.newsID)
    }

    private func scheduleFilterKey(for identity: FestivalIdentity) -> String {
        identity == FestivalEdition.current.identity
            ? "view/schedule/filtertype" : "festival/\(identity.storageKey)/schedule-filter/v1"
    }

    func scheduleFilter(for identity: FestivalIdentity) -> ScheduleFilter {
        let key = scheduleFilterKey(for: identity)
        let code = identity == FestivalEdition.current.identity
            ? (userDefaults.object(forKey: key) as? Int ?? 0) : userDefaults.integer(forKey: key)
        return ScheduleFilter.companion.stored(code: Int32(clamping: code))
    }

    func setScheduleFilter(_ filter: ScheduleFilter, for identity: FestivalIdentity) {
        objectWillChange.send()
        userDefaults.set(Int(filter.storedCode), forKey: scheduleFilterKey(for: identity))
    }

    func selectedMap(for identity: FestivalIdentity) -> String? {
        userDefaults.string(forKey: "festival/\(identity.storageKey)/selected-map/v1")
    }
    func setSelectedMap(_ id: String, for identity: FestivalIdentity) {
        userDefaults.set(id, forKey: "festival/\(identity.storageKey)/selected-map/v1")
    }

    func mapVisibility(for identity: FestivalIdentity) -> (categories: Set<String>, legend: Bool)? {
        let key = "festival/\(identity.storageKey)/map-visibility/v1"
        guard let value = userDefaults.dictionary(forKey: key),
            let categories = value["categories"] as? [String]
        else { return nil }
        return (Set(categories), value["legend"] as? Bool ?? true)
    }
    func setMapVisibility(categories: Set<String>, legend: Bool, for identity: FestivalIdentity) {
        userDefaults.set(
            ["categories": categories.sorted(), "legend": legend],
            forKey: "festival/\(identity.storageKey)/map-visibility/v1")
    }
}
