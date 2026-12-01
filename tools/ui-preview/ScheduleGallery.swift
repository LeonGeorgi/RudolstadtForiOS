import SwiftUI

@MainActor
enum ScheduleGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let appearance = dark ? "dark" : "light"
        let variants: [(name: String, title: String, tabs: Bool, empty: Bool, largeText: Bool)] = [
            ("list", "Day tabs", true, false, false),
            ("title-menu", "Day menu", false, false, false),
            ("empty", "Empty day", true, true, false),
            ("accessibility", "Large text", true, false, true),
        ]
        return variants.map { variant in
            let content = ScheduleGalleryScreen(showsDayTabs: variant.tabs, startsEmpty: variant.empty)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, variant.largeText ? .accessibility2 : .large)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "program-schedule-\(variant.name)-\(appearance)",
                title: "Schedule · \(variant.title) · \(appearance)", size: CGSize(width: 390, height: 844),
                content: AnyView(content), usesHostingView: true)
        }
    }
}

@MainActor
private struct ScheduleGalleryScreen: View {
    private struct Concert: Identifiable {
        let id: Int
        let day: String
        let title: String
        let time: String
        let stage: String
        var tag: String? = nil
        var isSaved = false
    }

    let showsDayTabs: Bool
    @State private var selectedDay: String?
    @State private var savedOnly = false
    @Environment(\.galleryShowsNavigation) private var showsNavigation
    @Environment(\.festivalAccentColor) private var accent

    init(showsDayTabs: Bool, startsEmpty: Bool) {
        self.showsDayTabs = showsDayTabs
        _selectedDay = State(initialValue: startsEmpty ? "so" : "fr")
    }

    private let days: [ScheduleScreenDay] = [
        .init(id: "do", shortLabel: "Do", label: "Donnerstag, 2. Juli"),
        .init(id: "fr", shortLabel: "Fr", label: "Freitag, 3. Juli"),
        .init(id: "sa", shortLabel: "Sa", label: "Samstag, 4. Juli"),
        .init(id: "so", shortLabel: "So", label: "Sonntag, 5. Juli"),
    ]
    private let concerts: [Concert] = [
        .init(id: 1, day: "fr", title: "Marla Moya", time: "17:00", stage: "Bühne Markt", isSaved: true),
        .init(id: 2, day: "fr", title: "La Vespa Cougourdon Ourchestra", time: "18:30", stage: "Neumarkt", tag: "Workshop"),
        .init(id: 3, day: "fr", title: "Duo Ruut", time: "20:00", stage: "Heinepark"),
        .init(id: 4, day: "fr", title: "Makatumbe", time: "21:30", stage: "Bühne Markt", isSaved: true),
        .init(id: 5, day: "sa", title: "Tanzhausgeiger", time: "19:00", stage: "Theater im Stadthaus"),
    ]

    var body: some View {
        Group {
            if showsNavigation {
                if #available(iOS 16.0, macOS 13.0, *) {
                    NavigationStack { screen }
                } else {
                    NavigationView { screen }
                }
            } else {
                list
            }
        }
        .tint(accent)
    }

    private var screen: some View {
        ScheduleScreenContent(days: days, selectedDay: $selectedDay, isPersonalPlan: false, showsDayTabs: showsDayTabs) {
            list
        } planLink: {
            Button(action: {}) { Label("schedule.plan.title", systemImage: "calendar.badge.checkmark") }
        } displayControl: {
            ScheduleDisplayControl(showsTimeline: false) {}
        } filterControl: {
            ScheduleFilterControl(isPersonalPlan: false, isActive: savedOnly) {
                Toggle("schedule.type.saved", isOn: $savedOnly)
            }
        }
    }

    private var list: some View {
        let shown = concerts.filter { $0.day == selectedDay && (!savedOnly || $0.isSaved) }
        return ScheduleListContent(dated: shown, undated: [], isSaved: \.isSaved) { concert in
            ScheduleEventRowContent(time: concert.time, title: concert.title, stage: concert.stage, tag: concert.tag) {
                ArtistPlaceholderImage()
                    .frame(width: FestivalListRowStyle.imageWidth, height: FestivalListRowStyle.imageHeight)
                    .clipShape(RoundedRectangle(cornerRadius: FestivalListRowStyle.imageCornerRadius))
                    .accessibilityHidden(true)
            } accessories: {
                EventSavedControlLabel(isSaved: concert.isSaved)
            }
        } transition: { _ in EmptyView() }
    }
}
