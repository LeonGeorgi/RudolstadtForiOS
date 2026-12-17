import SwiftUI

@MainActor
enum ScheduleTimelineGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let appearance = dark ? "dark" : "light"
        let cases: [(String, String, ScheduleTimelineZoomPreset, Bool)] = [
            ("standard", "Standard zoom · current time", .standard, false),
            ("overview", "Overview zoom · multiple stages", .overview, false),
            ("detail", "Detail zoom · wider concert tiles", .detail, false),
            ("empty", "Day without concerts", .standard, true),
        ]
        return cases.map { name, title, preset, startsEmpty in
            let content = ScheduleTimelineGalleryScreen(preset: preset, startsEmpty: startsEmpty, dark: dark)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "program-timeline-\(name)-\(appearance)",
                title: "Programme timeline · \(title) · \(appearance)", size: CGSize(width: 390, height: 844),
                content: AnyView(content), usesHostingView: true)
        }
    }
}

@MainActor
private struct ScheduleTimelineGalleryScreen: View {
    private struct Venue: Identifiable { let id: Int }
    private struct Concert: Identifiable {
        let id: Int
        let tile: ScheduleEventTileData
    }

    let dark: Bool
    @State private var selectedDay: String?
    @State private var heightPerHour: CGFloat
    @State private var columnWidth: CGFloat
    @State private var previousDayAtEnd: String?
    @State private var showsEndTimeInformation = false
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    private let days: [ScheduleScreenDay] = [
        .init(id: "do", shortLabel: "Do", label: "Donnerstag, 2. Juli"),
        .init(id: "fr", shortLabel: "Fr", label: "Freitag, 3. Juli"),
        .init(id: "sa", shortLabel: "Sa", label: "Samstag, 4. Juli"),
        .init(id: "so", shortLabel: "So", label: "Sonntag, 5. Juli"),
    ]

    private static let fridayStart = Date(timeIntervalSince1970: 1_783_087_200)
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.timeZone = TimeZone(identifier: "Europe/Berlin")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    init(preset: ScheduleTimelineZoomPreset, startsEmpty: Bool, dark: Bool) {
        self.dark = dark
        _selectedDay = State(initialValue: startsEmpty ? "so" : "fr")
        _heightPerHour = State(initialValue: preset.heightPerHour)
        _columnWidth = State(initialValue: preset.columnWidth)
    }

    var body: some View {
        Group {
            if showsNavigation {
                NavigationStack {
                    ScheduleScreenContent(days: days, selectedDay: $selectedDay, isPersonalPlan: false,
                                          showsDayTabs: true) {
                        dayContent
                    } planLink: {
                        Button(action: {}) { Label("schedule.plan.title", systemImage: "calendar.badge.checkmark") }
                    } displayControl: {
                        ScheduleDisplayControl(showsTimeline: true) {}
                    } filterControl: {
                        ScheduleFilterControl(isActive: false) {
                            Text("schedule.type.all")
                        }
                    }
                }
            } else {
                dayContent
            }
        }
        .tint(.rudolstadt)
        .alert("schedule.endtimes.notice", isPresented: $showsEndTimeInformation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("schedule.endtimes.warning")
        }
    }

    private var dayContent: some View {
        let index = days.firstIndex { $0.id == selectedDay } ?? 1
        let firstTick = Self.fridayStart.addingTimeInterval(Double(index - 1) * 86_400)
        let ticks = (0..<16).map { index in
            let date = firstTick.addingTimeInterval(Double(index) * 1_800)
            return ScheduleTimelineTick(date: date, label: Self.timeFormatter.string(from: date))
        }
        return ScheduleTimelineDayContent(ticks: ticks, stages: stages(on: index, startingAt: firstTick),
            clock: .fixed(Self.fridayStart.addingTimeInterval(2_100)), timeLabel: Self.timeFormatter.string,
            heightPerHour: $heightPerHour, columnWidth: $columnWidth,
            previousDayLabel: days.indices.contains(index - 1) ? days[index - 1].label : nil,
            nextDayLabel: days.indices.contains(index + 1) ? days[index + 1].label : nil,
            initialAtEnd: previousDayAtEnd == selectedDay && selectedDay != nil,
            onShowEndTimeInformation: { showsEndTimeInformation = true },
            onDayPull: { direction in
                let destination = index + (direction == .next ? 1 : -1)
                guard days.indices.contains(destination) else { return }
                let id = days[destination].id
                previousDayAtEnd = direction == .previous ? id : nil
                selectedDay = id
            }, showsZoomMenu: showsNavigation,
            emptyState: ScheduleEmptyDay(dayName: days[index].label.components(separatedBy: ",").first,
                                         hasOtherDays: days.count > 1)
        ) { _, label in
            label
        } eventTile: { concert, width, height in
            ScheduleEventTile(width: width, height: height, data: concert.tile)
        }
        .id(selectedDay)
        .onChange(of: selectedDay) { id in
            if previousDayAtEnd != id { previousDayAtEnd = nil }
        }
    }

    private func stages(on day: Int, startingAt date: Date) -> [ScheduleTimelineStageColumn<Venue, Concert>] {
        guard day == 1 || day == 2 else { return [] }
        let cases = TileFixture.cases(dark: dark)
        let columns: [(title: String, color: Color, slots: [(minutes: Int, duration: Int, fixture: Int)])] = [
            ("Große Bühne Markt", .stageType1, [(0, 45, 0), (90, 60, 5), (225, 90, 2), (360, 60, 1)]),
            ("Neumarkt", .stageType1, [(30, 60, 1), (120, 75, 4), (270, 90, 5)]),
            ("Heinepark", .stageType2, [(0, 60, 2), (105, 90, 3), (300, 45, 6)]),
            ("Theater im Stadthaus", .stageType2, [(15, 60, 6), (150, 45, 7), (240, 90, 0)]),
            ("Handwerkerhof", .stageType3, [(60, 60, 7), (135, 60, 4), (315, 60, 3)]),
        ]
        return columns.enumerated().map { index, column in
            let venue = Venue(id: index + 1)
            let events = column.slots.enumerated().map { position, slot in
                let start = date.addingTimeInterval(Double(slot.minutes) * 60)
                let fixture = cases[(slot.fixture + day - 1) % cases.count]
                let concert = Concert(id: 10 * index + position,
                    tile: fixture.tileData(at: Self.timeFormatter.string(from: start)))
                return ScheduleTimelineEventSlot(presentation: concert,
                    startHours: CGFloat(slot.minutes) / 60 + 0.25, durationMinutes: slot.duration)
            }
            return ScheduleTimelineStageColumn(id: venue.id, stage: venue, title: column.title,
                badge: DetailStageBadgeData(code: String(venue.id), color: column.color), events: events)
        }
    }
}
