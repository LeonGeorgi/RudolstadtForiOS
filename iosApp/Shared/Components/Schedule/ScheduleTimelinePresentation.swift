import CoreGraphics
import Foundation

struct ScheduleTimelineTick {
    let date: Date
    let label: String
}

enum ScheduleTimelineClock {
    case minuteUpdates
    case fixed(Date)
}

struct ScheduleTimelineStageColumn<Stage: Identifiable, Entry: Identifiable>: Identifiable {
    let id: Stage.ID
    let stage: Stage
    let title: String
    let badge: DetailStageBadgeData
    let events: [ScheduleTimelineEventSlot<Entry>]
}

struct ScheduleTimelineEventSlot<Entry: Identifiable>: Identifiable {
    let presentation: Entry
    let startHours: CGFloat
    let durationMinutes: Int

    var id: Entry.ID { presentation.id }

    func frame(
        columnIndex: Int, columnWidth: CGFloat, timeWidth: CGFloat,
        columnSpacing: CGFloat, heightPerHour: CGFloat
    ) -> CGRect {
        CGRect(
            x: timeWidth + columnSpacing + CGFloat(columnIndex) * (columnWidth + columnSpacing),
            y: startHours * heightPerHour,
            width: columnWidth,
            height: CGFloat(durationMinutes) / 60 * heightPerHour)
    }
}
