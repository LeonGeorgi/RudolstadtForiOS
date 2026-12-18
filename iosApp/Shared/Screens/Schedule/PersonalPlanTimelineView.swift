import MapKit
import RudolstadtCore
import SwiftUI

extension EventContext: PersonalPlanConcert {
    var id: Int { event.id }
    var time: String { event.timeAsString }
}

struct PersonalPlanTimelineView: View {
    let events: [Event]
    let unknownTime: [Event]
    let unknownDate: [Event]

    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @Environment(\.festivalAccentColor) private var accent
    private var eventContext = EventContextReader()

    var body: some View {
        let entries = PlanDayTimeline.shared.entries(
            events: events, transfer: festivalData.programDetails.transfer)
        PersonalPlanTimelineContent(
            entries: entries.map(entryPresentation), unknownTime: unknownTime.map { eventContext($0) },
            unknownDate: unknownDate.map { eventContext($0) }, concert: concertCard)
    }

    private func entryPresentation(_ entry: PlanTimelineEntry) -> PersonalPlanTimelineEntry<EventContext> {
        PersonalPlanTimelineEntry(
            concert: eventContext(entry.event), hasBreakBefore: entry.hasDashedConnectorBefore,
            walk: entry.incomingWalks.isEmpty ? nil : walkPresentation(entry),
            conflictDescription: entry.hasConflict ? conflictDescription(entry) : nil)
    }

    private func conflictDescription(_ entry: PlanTimelineEntry) -> String {
        let formatter = ListFormatter()
        formatter.locale = locale
        let artists = entry.previousConflicts.map { $0.artist.formattedName }
        let names = formatter.string(from: artists) ?? artists.joined(separator: ", ")
        return String(
            format: NSLocalizedString("schedule.plan.conflict_with", comment: ""), locale: locale, names)
    }

    private func walkPresentation(_ entry: PlanTimelineEntry) -> PersonalPlanWalk {
        PersonalPlanWalk(
            departureTime: entry.departureTimestamp.map {
                timeLabel(Date(timeIntervalSince1970: $0.doubleValue))
            }, duration: walkingTime(entry),
            routes: entry.incomingWalks.enumerated()
                .map { index, walk in
                    PersonalPlanWalk.Route(
                        id: index, title: routeTitle(walk),
                        open: walk.from.hasLocation && walk.to.hasLocation ? { Self.openRoute(walk) } : nil)
                })
    }

    private var calendar: Calendar {
        festivalData.metadata?.calendar ?? FestivalDateUtilities.festivalCalendar
    }

    private func timeLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func walkingTime(_ entry: PlanTimelineEntry) -> String {
        guard !entry.hasUnknownWalkingTime, let minimum = entry.minimumWalkingMinutes?.intValue,
            let maximum = entry.maximumWalkingMinutes?.intValue
        else { return String(localized: "schedule.plan.walking.unknown") }
        let key = minimum == maximum ? "schedule.plan.walk_minutes" : "schedule.plan.walk_minutes_range"
        return String(format: NSLocalizedString(key, comment: ""), locale: locale, minimum, maximum)
    }

    private func routeTitle(_ walk: PlanTimelineWalk) -> String {
        String(
            format: NSLocalizedString("schedule.plan.route_from_to", comment: ""), locale: locale,
            walk.from.localizedName, walk.to.localizedName)
    }

    private static func openRoute(_ walk: PlanTimelineWalk) {
        let items = [walk.from, walk.to]
            .map { stage in
                let item = MKMapItem(
                    placemark: MKPlacemark(
                        coordinate: CLLocationCoordinate2D(
                            latitude: stage.latitude, longitude: stage.longitude)))
                item.name = stage.localizedName
                return item
            }
        MKMapItem.openMaps(
            with: items,
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }

    private func concertCard(_ context: EventContext) -> some View {
        let event = context.event
        let title = event.artist.formattedName
        let stage = event.stage.localizedName
        return PersonalPlanConcertCard(concert: context) {
            NavigationLink(value: context.destination) {
                PlanConcertContent(
                    title: title, stage: stage, isSaved: context.isSaved, accent: accent,
                    suggestionLabel: Text("schedule.plan.suggestion")
                ) { ArtistImageView(artist: event.artist, fullImage: false, loadingStyle: .quiet) }
            }
            .buttonStyle(.plain).accessibilityLabel("\(context.time), \(title), \(stage)")
            .accessibilityValue(
                context.isSaved ? Text("event.saved.value.saved") : Text("schedule.plan.recommended")
            )
            .accessibilityIdentifier("personal-plan-event-\(context.id)")
            .eventContextMenu(context)
        } bookmark: {
            EventSavedIcon(event: event, isSaved: context.isSaved, foregroundColor: .primary)
        }
    }
}
