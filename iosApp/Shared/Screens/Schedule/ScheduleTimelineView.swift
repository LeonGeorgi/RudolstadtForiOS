import RudolstadtCore
import SwiftUI

typealias ScheduleTimelineStagePresentation = ScheduleTimelineStageColumn<
    Stage, ScheduleTimelineEventPresentation
>
typealias ScheduleTimelinePositionedEvent = ScheduleTimelineEventSlot<ScheduleTimelineEventPresentation>

struct ScheduleTimelineView: View {
    private var eventContext = EventContextReader()
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale
    @Environment(\.festivalData) private var festivalData
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heightPerHour = ScheduleTimelineZoom.defaultHeightPerHour
    @State private var columnWidth = ScheduleTimelineZoom.defaultColumnWidth
    @State private var enteringAtEnd: String?
    @State private var dayPullDirection: ScheduleTimelineDayPull.Direction = .next

    let days: [FestivalDay]
    let index: Int
    let layout: ProgramTimelineData
    @Binding var selectedDay: String?
    let emptyState: ScheduleEmptyDay
    @State private var isShowingEndTimeInformation = false

    var body: some View {
        ZStack {
            timeline
                .id(days[index].id).transition(dayTransition)
                .onChange(of: selectedDay) { _, id in if enteringAtEnd != id { enteringAtEnd = nil } }
        }
        .clipped()
        .alert("schedule.endtimes.notice", isPresented: $isShowingEndTimeInformation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("schedule.endtimes.warning")
        }
    }

    private var dayTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: dayPullDirection == .next ? .bottom : .top).combined(with: .opacity),
            removal: .opacity)
    }

    private func changeDay(_ direction: ScheduleTimelineDayPull.Direction) {
        let destination = index + (direction == .next ? 1 : -1)
        guard days.indices.contains(destination) else { return }
        let id = days[destination].id
        dayPullDirection = direction
        withAnimation(.easeOut(duration: reduceMotion ? 0.15 : 0.32)) {
            enteringAtEnd = direction == .previous ? id : nil
            selectedDay = id
        }
    }

    private func dayLabel(at index: Int) -> String? {
        guard days.indices.contains(index) else { return nil }
        return days[index]
            .scheduleLabel(
                calendar: festivalData.metadata?.calendar ?? FestivalDateUtilities.festivalCalendar,
                locale: locale)
    }

    private var timeline: some View {
        let formatter = ListFormatter()
        formatter.locale = locale
        let stages = layout.nativeColumns(locale: locale, colorScheme: colorScheme) { event in
            ScheduleTimelineEventPresentation(
                context: eventContext(event), locale: locale,
                colorScheme: colorScheme, countryFormatter: formatter)
        }
        let ticks = layout.nativeTicks.map { date in
            ScheduleTimelineTick(date: date, label: dateFormatter.string(from: date))
        }
        return ScheduleTimelineDayContent(
            ticks: ticks, stages: stages, clock: .minuteUpdates, timeLabel: dateFormatter.string,
            heightPerHour: $heightPerHour, columnWidth: $columnWidth, previousDayLabel: dayLabel(at: index - 1),
            nextDayLabel: dayLabel(at: index + 1), initialAtEnd: enteringAtEnd == days[index].id,
            onShowEndTimeInformation: { isShowingEndTimeInformation = true },
            onDayPull: changeDay, emptyState: emptyState
        ) { stage, label in
            NavigationLink(value: AppNavigationRoute.stage(id: stage.id, highlightedEventId: nil)) { label }
                .buttonStyle(.plain)
                .contextMenu {
                    if stage.hasLocation {
                        Button {
                            StageMapView.openInMaps(stage: stage)
                        } label: {
                            Text("schedule.context.open_in_maps")
                            Image(systemName: "map")
                        }
                    }
                } preview: {
                    StagePreview(stage: stage)
                }
        } eventTile: { presentation, width, height in
            ScheduleTimelineEventCell(width: width, height: height, presentation: presentation)
        }
    }
}

private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    formatter.calendar = FestivalDateUtilities.festivalCalendar
    formatter.timeZone = FestivalConfiguration.timeZone
    return formatter
}()

extension FestivalData {
    func timeline(for events: [Event], on day: FestivalDay) -> ProgramTimelineData {
        let sections = ProgramSchedule.shared.sections(events: events, dayNumber: nil, dayID: day.id)
        return ProgramTimeline.shared.build(
            events: sections.scheduled,
            zone: (metadata?.calendar ?? FestivalDateUtilities.festivalCalendar).timeZone.identifier,
            layout: .stacked,
            placePrecedes: { KotlinBoolean(bool: Stage.precedes($0, $1)) })
    }
}

extension ProgramTimelineData {
    var nativeTicks: [Date] { ticks.map { Date(timeIntervalSince1970: $0.doubleValue) } }
    func nativeColumns(
        locale: Locale, colorScheme: ColorScheme, prepareEvent: (Event) -> ScheduleTimelineEventPresentation
    ) -> [ScheduleTimelineStagePresentation] {
        let origin = firstStart?.doubleValue
        return columns.map { column in
            let stage = column.place
            let events = column.events.compactMap { event -> ScheduleTimelinePositionedEvent? in
                guard let origin, let start = event.startTimestamp?.doubleValue else { return nil }
                return ScheduleTimelinePositionedEvent(
                    presentation: prepareEvent(event), startHours: 0.25 + CGFloat((start - origin) / 3600),
                    durationMinutes: event.durationMinutes ?? 60)
            }
            return ScheduleTimelineStagePresentation(
                id: stage.id, stage: stage, title: stage.localizedName(locale: locale),
                badge: DetailStageBadgeData(
                    code: stage.displayCode, systemImage: stage.mapCategory?.systemImageName ?? "mappin",
                    color: StageNumber.baseColor(for: stage, colorScheme: colorScheme)), events: events)
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        let data = PreviewMockData.festivalData
        if let day = data.days.first {
            ScheduleTimelineView(
                days: data.days, index: 0, layout: data.timeline(for: data.events, on: day),
                selectedDay: .constant(nil), emptyState: ScheduleEmptyDay())
        }
    }
    .previewMockEnvironment(suiteName: "ScheduleTimelineViewPreview")
}
#endif
