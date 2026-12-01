import MapKit
import RudolstadtCore
import SwiftUI

struct PersonalPlanTimelineView: View {
    let events: [Event]
    let unknownTime: [Event]
    let unknownDate: [Event]

    @Environment(\.festivalData) private var festivalData
    @Environment(\.locale) private var locale
    @EnvironmentObject private var profile: FestivalProfileStore

    var body: some View {
        let entries = PlanDayTimeline.shared.entries(events: events, transfer: festivalData.coreWalkingTransfers)
        let eventsByID = Dictionary(
            (entries.map(\.event) + unknownTime + unknownDate).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        PersonalPlanTimelineContent(
            entries: entries.map(entryPresentation),
            unknownTime: unknownTime.map(concertPresentation),
            unknownDate: unknownDate.map(concertPresentation),
            openRoute: { eventID, routeID in
                guard let entry = entries.first(where: { $0.event.id == eventID }),
                    entry.incomingWalks.indices.contains(routeID)
                else { return }
                openRoute(entry.incomingWalks[routeID])
            }
        ) { concert in
            if let event = eventsByID[concert.id] {
                PlanConcertLink(event: event, concert: concert)
            }
        }
    }

    private func concertPresentation(_ event: Event) -> PersonalPlanConcert {
        PersonalPlanConcert(
            id: event.id, title: event.artist.formattedName, stage: event.stage.localizedName,
            time: event.timeAsString, isSaved: profile.isEventSaved(event.id)
        )
    }

    private func entryPresentation(_ entry: PlanTimelineEntry) -> PersonalPlanTimelineEntry {
        PersonalPlanTimelineEntry(
            concert: concertPresentation(entry.event),
            hasBreakBefore: entry.hasDashedConnectorBefore,
            walk: entry.incomingWalks.isEmpty ? nil : walkPresentation(entry),
            conflictDescription: entry.hasConflict ? conflictDescription(entry) : nil
        )
    }

    private func conflictDescription(_ entry: PlanTimelineEntry) -> String {
        let formatter = ListFormatter()
        formatter.locale = locale
        let artists = entry.previousConflicts.map { $0.artist.formattedName }
        let names = formatter.string(from: artists) ?? artists.joined(separator: ", ")
        return String(
            format: NSLocalizedString("schedule.plan.conflict_with", comment: ""),
            locale: locale, names)
    }

    private func walkPresentation(_ entry: PlanTimelineEntry) -> PersonalPlanWalk {
        PersonalPlanWalk(
            departureTime: entry.departureTimestamp.map { timeLabel(Date(timeIntervalSince1970: $0.doubleValue)) },
            duration: walkingTime(entry),
            routes: entry.incomingWalks.enumerated().map { index, walk in
                PersonalPlanWalk.Route(id: index, title: routeTitle(walk), isAvailable: canOpenRoute(walk))
            }
        )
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
        guard !entry.hasUnknownWalkingTime,
            let minimum = entry.minimumWalkingMinutes?.intValue,
            let maximum = entry.maximumWalkingMinutes?.intValue
        else { return String(localized: "schedule.plan.walking.unknown") }
        let key = minimum == maximum ? "schedule.plan.walk_minutes" : "schedule.plan.walk_minutes_range"
        return String(format: NSLocalizedString(key, comment: ""), locale: locale, minimum, maximum)
    }

    private func routeTitle(_ walk: PlanTimelineWalk) -> String {
        String(
            format: NSLocalizedString("schedule.plan.route_from_to", comment: ""),
            locale: locale, walk.from.localizedName, walk.to.localizedName)
    }

    private func canOpenRoute(_ walk: PlanTimelineWalk) -> Bool {
        walk.from.hasLocation && walk.to.hasLocation
    }

    private func openRoute(_ walk: PlanTimelineWalk) {
        guard canOpenRoute(walk) else { return }
        let items = [walk.from, walk.to].map { stage in
            let item = MKMapItem(placemark: MKPlacemark(coordinate:
                CLLocationCoordinate2D(latitude: stage.latitude, longitude: stage.longitude)))
            item.name = stage.localizedName
            return item
        }
        MKMapItem.openMaps(with: items, launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
        ])
    }
}

private struct PlanConcertLink: View {
    let event: Event
    let concert: PersonalPlanConcert
    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @EnvironmentObject private var settings: UserSettings
    @Environment(\.festivalAccentColor) private var accent

    var body: some View {
        PersonalPlanConcertCard(concert: concert) {
            NavigationLink(
                value: festivalData.eventDestination(event, alwaysShowDetails: settings.alwaysShowEventDetails)
            ) {
                PlanConcertContent(
                    title: concert.title, stage: concert.stage, isSaved: concert.isSaved, accent: accent,
                    suggestionLabel: Text("schedule.plan.suggestion")
                ) {
                    ArtistImageView(artist: event.artist, fullImage: false, loadingStyle: .quiet)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(concert.time), \(concert.title), \(concert.stage)")
            .accessibilityValue(concert.isSaved
                ? Text("event.saved.value.saved") : Text("schedule.plan.recommended"))
            .accessibilityIdentifier("personal-plan-event-\(concert.id)")
            .eventContextMenu(
                event: event,
                state: EventContextPreviewState(event: event, profile: profile, friends: friends, settings: settings),
                onToggleSaved: { profile.toggleSavedEvent(event) }
            )
        } bookmark: {
            EventSavedIcon(event: event, isSaved: concert.isSaved, foregroundColor: .primary) {
                profile.toggleSavedEvent(event)
            }
        }
    }
}
