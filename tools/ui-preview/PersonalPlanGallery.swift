import SwiftUI

@MainActor
enum PersonalPlanGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let appearance = dark ? "dark" : "light"
        let examples = [
            ("day", "Day with walking routes and recommendations", "fr", DynamicTypeSize.large),
            ("conflict", "Conflicting concerts and unknown times", "sa", .large),
            ("empty", "Empty day", "so", .large),
            ("accessibility", "Large text", "sa", .accessibility2),
        ]
        return examples.map { name, title, day, textSize in
            let screen = PersonalPlanGalleryScreen(selectedDay: day)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, textSize)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "personal-plan-\(name)-\(appearance)",
                title: "Personal plan · \(title) · \(appearance)", size: CGSize(width: 390, height: 844),
                content: AnyView(screen), usesHostingView: true)
        }
    }
}

private struct PersonalPlanGalleryScreen: View {
    @State private var selectedDay: String?
    @State private var showsRecommendations = true
    @State private var savedConcerts: Set<Int> = [1, 3, 4, 5, 6, 7]
    @Environment(\.galleryShowsNavigation) private var showsNavigation
    @Environment(\.festivalAccentColor) private var accent

    init(selectedDay: String) {
        _selectedDay = State(initialValue: selectedDay)
    }

    var body: some View {
        Group {
            if showsNavigation {
                if #available(macOS 13.0, *) {
                    NavigationStack { screen }
                } else {
                    NavigationView { screen }
                }
            } else {
                timeline
            }
        }
        .tint(accent)
    }

    private var screen: some View {
        ScheduleScreenContent(days: days, selectedDay: $selectedDay, isPersonalPlan: true, showsDayTabs: false) {
            timeline
        } planLink: {
            EmptyView()
        } displayControl: {
            EmptyView()
        } filterControl: {
            ScheduleFilterControl(isPersonalPlan: true, isActive: showsRecommendations) {
                Toggle("schedule.plan.show_recommendations", isOn: $showsRecommendations)
            }
        }
    }

    private var timeline: some View {
        let unknownTime = concert(6, "Duo Ruut", stage: "Bühne Markt", time: "")
        let unknownDate = concert(7, "Marla Moya", stage: "Neumarkt", time: "")
        return PersonalPlanTimelineContent(
            entries: entries,
            unknownTime: selectedDay == "sa" && includes(unknownTime) ? [unknownTime] : [],
            unknownDate: selectedDay == "sa" && includes(unknownDate) ? [unknownDate] : [],
            openRoute: { _, _ in }
        ) { concert in
            PersonalPlanConcertCard(concert: concert) {
                PlanConcertContent(title: concert.title, stage: concert.stage, isSaved: concert.isSaved,
                    accent: accent, suggestionLabel: Text("schedule.plan.suggestion")) {
                    ArtistPlaceholderImage()
                }
            } bookmark: {
                Button {
                    if savedConcerts.contains(concert.id) {
                        savedConcerts.remove(concert.id)
                    } else {
                        savedConcerts.insert(concert.id)
                    }
                } label: {
                    EventSavedControlLabel(isSaved: concert.isSaved, animatesChanges: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(concert.isSaved ? "event.saved.remove" : "event.saved.add"))
            }
        }
    }

    private let days: [ScheduleScreenDay] = [
        .init(id: "do", shortLabel: "Do", label: "Donnerstag, 2. Juli"),
        .init(id: "fr", shortLabel: "Fr", label: "Freitag, 3. Juli"),
        .init(id: "sa", shortLabel: "Sa", label: "Samstag, 4. Juli"),
        .init(id: "so", shortLabel: "So", label: "Sonntag, 5. Juli"),
    ]

    private var entries: [PersonalPlanTimelineEntry] {
        switch selectedDay {
        case "fr":
            let first = concert(1, "Marla Moya", stage: "Bühne Markt", time: "17:00")
            let second = concert(2, "Makatumbe", stage: "Neumarkt", time: "18:30")
            let third = concert(3, "Duo Ruut", stage: "Heinepark", time: "20:30")
            var entries: [PersonalPlanTimelineEntry] = []
            if includes(first) { entries.append(.init(concert: first)) }
            if includes(second) {
                let route = entries.isEmpty ? nil : walk(
                    from: "Bühne Markt", to: "Neumarkt", departure: "18:22", duration: "8 Min. Fußweg")
                entries.append(.init(concert: second, walk: route))
            }
            if includes(third) {
                let route = entries.last.map { entry in
                    walk(from: entry.concert.stage, to: "Heinepark", departure: "20:15", duration: "15 Min. Fußweg")
                }
                entries.append(.init(concert: third, hasBreakBefore: !entries.isEmpty, walk: route))
            }
            return entries
        case "sa":
            let first = concert(4, "Makatumbe", stage: "Neumarkt", time: "18:15")
            let second = concert(5, "La Vespa Cougourdon Ourchestra", stage: "Bühne Markt", time: "18:30")
            return [
                PersonalPlanTimelineEntry(concert: first),
                PersonalPlanTimelineEntry(concert: second,
                    conflictDescription: includes(first) ? "Möglicher Zeitkonflikt mit Makatumbe" : nil),
            ].filter { includes($0.concert) }
        default:
            return []
        }
    }

    private func includes(_ concert: PersonalPlanConcert) -> Bool {
        showsRecommendations || concert.isSaved
    }

    private func concert(_ id: Int, _ title: String, stage: String, time: String) -> PersonalPlanConcert {
        PersonalPlanConcert(id: id, title: title, stage: stage, time: time, isSaved: savedConcerts.contains(id))
    }

    private func walk(from: String, to: String, departure: String, duration: String) -> PersonalPlanWalk {
        PersonalPlanWalk(departureTime: departure, duration: duration,
            routes: [.init(id: 0, title: "Fußweg von \(from) nach \(to)", isAvailable: true)])
    }
}
