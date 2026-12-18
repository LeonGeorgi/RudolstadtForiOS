import RudolstadtCore
import SwiftUI

typealias ScheduleTimelineStagePresentation = ScheduleTimelineStageColumn<
    Stage, ScheduleTimelineEventPresentation
>
typealias ScheduleTimelinePositionedEvent = ScheduleTimelineEventSlot<ScheduleTimelineEventPresentation>

struct ScheduleTimelineView: View {
    let events: [Event]
    @Binding var selectedDay: String?
    var emptyState = ScheduleEmptyDay()
    @Environment(\.festivalData) private var festivalData
    @State private var isShowingEndTimeInformation = false

    var body: some View {
        let days = ProgramTimeline.shared.buildDays(
            events: events, days: festivalData.days,
            zone: (festivalData.metadata?.calendar ?? FestivalDateUtilities.festivalCalendar).timeZone
                .identifier, placePrecedes: { KotlinBoolean(bool: Stage.precedes($0, $1)) })
        ScheduleTimelineContentView(
            days: days, selectedDay: $selectedDay, emptyState: emptyState,
            onShowEndTimeInformation: { isShowingEndTimeInformation = true }
        )
        .alert("schedule.endtimes.notice", isPresented: $isShowingEndTimeInformation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("schedule.endtimes.warning")
        }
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
        ScheduleTimelineView(events: PreviewMockData.festivalData.events, selectedDay: .constant(nil))
    }
    .previewMockEnvironment(suiteName: "ScheduleTimelineViewPreview")
}
#endif
