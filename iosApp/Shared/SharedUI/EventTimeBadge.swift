import SwiftUI

struct EventTimeBadge: View {
    @Environment(\.festivalAccentColor) private var festivalAccentColor
    let event: Event
    var size: CGFloat = 52
    var headerColor: Color? = nil

    var body: some View {
        TimeBadge(
            weekday: event.startDate == nil && event.knownDate == nil ? nil : event.shortWeekDay,
            time: event.startDate == nil ? nil : event.timeAsString,
            accentColor: festivalAccentColor,
            headerPrefersDarkForeground: headerColor?.prefersDarkForeground ?? false,
            size: size, headerColor: headerColor)
            .accessibilityLabel(Text("\(event.shortWeekDay) \(event.timeAsString)"))
    }
}

#if DEBUG
struct EventTimeBadge_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 16) {
            EventTimeBadge(event: .example)
            EventTimeBadge(event: previewEvent(dayInJuly: 4, timeAsString: "09:30"))
            EventTimeBadge(event: previewEvent(dayInJuly: 5, timeAsString: "23:45"))
        }
        .padding()
        .previewLayout(.sizeThatFits)
    }

    private static func previewEvent(dayInJuly: Int, timeAsString: String) -> Event {
        Event(
            id: dayInJuly * 100,
            dayInJuly: dayInJuly,
            timeAsString: timeAsString,
            stage: .example,
            artist: .example,
            tag: nil
        )
    }
}
#endif
