import RudolstadtCore
import SwiftUI

struct ScheduleTimelineContentView: View {
    @Environment(\.locale) private var locale
    @Environment(\.festivalData) private var festivalData
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heightPerHour = ScheduleTimelineZoom.defaultHeightPerHour
    @State private var columnWidth = ScheduleTimelineZoom.defaultColumnWidth
    @State private var enteringAtEnd: String?
    @State private var dayPullDirection: ScheduleTimelineDayPull.Direction = .next

    let days: [ProgramTimelineDay]
    @Binding var selectedDay: String?
    let estimatedEventDurations: [Int: Int]?
    let onShowEndTimeInformation: () -> Void

    var body: some View {
        ZStack {
            selectedDayContent
        }
        .clipped()
    }

    private var dayTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: dayPullDirection == .next ? .bottom : .top)
                .combined(with: .opacity),
            removal: .opacity)
    }

    @ViewBuilder
    private var selectedDayContent: some View {
        if let index = days.firstIndex(where: { $0.day.date.id == selectedDay })
            ?? days.indices.first
        {
            let day = days[index]
            ScheduleTimelineSelectedDay(
                day: day, heightPerHour: $heightPerHour, columnWidth: $columnWidth,
                estimatedEventDurations: estimatedEventDurations,
                previousDayLabel: dayLabel(at: index - 1), nextDayLabel: dayLabel(at: index + 1),
                initialAtEnd: enteringAtEnd == day.day.date.id,
                onShowEndTimeInformation: onShowEndTimeInformation,
                onDayPull: { direction in
                    let destination = index + (direction == .next ? 1 : -1)
                    guard days.indices.contains(destination) else { return }
                    let id = days[destination].day.date.id
                    dayPullDirection = direction
                    withAnimation(.easeOut(duration: reduceMotion ? 0.15 : 0.32)) {
                        enteringAtEnd = direction == .previous ? id : nil
                        selectedDay = id
                    }
                }
            )
            .id(day.day.date.id)
            .transition(dayTransition)
            .onChange(of: selectedDay) { _, id in
                if enteringAtEnd != id { enteringAtEnd = nil }
            }
        } else {
            Text("schedule.empty.description")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }
    private func dayLabel(at index: Int) -> String? {
        guard days.indices.contains(index) else { return nil }
        return days[index].day.native.scheduleLabel(
            calendar: festivalData.metadata?.calendar ?? FestivalDateUtilities.festivalCalendar,
            locale: locale)
    }

}

private struct ScheduleTimelineSelectedDay: View {
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings
    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var colorScheme
    let day: ProgramTimelineDay
    @Binding var heightPerHour: CGFloat
    @Binding var columnWidth: CGFloat
    let estimatedEventDurations: [Int: Int]?
    let previousDayLabel: String?
    let nextDayLabel: String?
    let initialAtEnd: Bool
    let onShowEndTimeInformation: () -> Void
    let onDayPull: (ScheduleTimelineDayPull.Direction) -> Void

    var body: some View {
        let formatter = ListFormatter()
        formatter.locale = locale
        let stages = day.timeline.nativeColumns(locale: locale, colorScheme: colorScheme) { event in
            ScheduleTimelineEventPresentation(
                event: event, duration: estimatedEventDurations?[event.id] ?? 60,
                contextPreviewState: EventContextPreviewState(
                    event: event, profile: profile, friends: friends, settings: settings),
                locale: locale, colorScheme: colorScheme, countryFormatter: formatter)
        }
        let ticks = day.timeline.nativeTicks.map { date in
            ScheduleTimelineTick(date: date, label: dateFormatter.string(from: date))
        }
        return ScheduleTimelineDayContent(
            ticks: ticks, stages: stages, clock: .minuteUpdates, timeLabel: dateFormatter.string,
            heightPerHour: $heightPerHour, columnWidth: $columnWidth,
            previousDayLabel: previousDayLabel, nextDayLabel: nextDayLabel,
            initialAtEnd: initialAtEnd, onShowEndTimeInformation: onShowEndTimeInformation,
            onDayPull: onDayPull
        ) { stage, label in
            NavigationLink(value: AppNavigationRoute.stage(id: stage.id, highlightedEventId: nil)) {
                label
            }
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
            ScheduleTimelineEventCell(width: width, height: height, presentation: presentation) {
                profile.toggleSavedEvent(presentation.event)
            }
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
