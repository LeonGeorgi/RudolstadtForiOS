import SwiftUI

struct PersonalPlanConcert: Identifiable {
    let id: Int
    let title: String
    let stage: String
    let time: String
    let isSaved: Bool
}

struct PersonalPlanWalk {
    struct Route: Identifiable {
        let id: Int
        let title: String
        let isAvailable: Bool
    }

    let departureTime: String?
    let duration: String
    let routes: [Route]
}

struct PersonalPlanTimelineEntry: Identifiable {
    let concert: PersonalPlanConcert
    var hasBreakBefore = false
    var walk: PersonalPlanWalk? = nil
    var conflictDescription: String? = nil

    var id: Int { concert.id }
}

struct PersonalPlanTimelineContent<Concert: View>: View {
    let entries: [PersonalPlanTimelineEntry]
    let unknownTime: [PersonalPlanConcert]
    let unknownDate: [PersonalPlanConcert]
    let openRoute: (PersonalPlanTimelineEntry.ID, PersonalPlanWalk.Route.ID) -> Void
    @ViewBuilder let concert: (PersonalPlanConcert) -> Concert

    @Environment(\.festivalAccentColor) private var accent
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .callout) private var timeWidth = 48.0

    private var concertsBySection: [[PersonalPlanConcert]] {
        [entries.map(\.concert), unknownTime, unknownDate]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if entries.isEmpty && unknownTime.isEmpty && unknownDate.isEmpty {
                    Text("schedule.plan.empty")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                }

                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 0) {
                        if entry.id != entries.first?.id {
                            connector(hasBreak: entry.hasBreakBefore)
                        }
                        if let walk = entry.walk {
                            timelineRow(time: walk.departureTime, marker: .walk) {
                                PlanWalkContent(walkingTime: walk.duration) {
                                    routeControl(walk.routes, entryID: entry.id)
                                }
                            }
                            connector(hasBreak: false)
                        }
                        scheduledConcert(entry)
                    }
                }
                unplacedSection(unknownTime, title: "event.time.unknown")
                unplacedSection(unknownDate, title: "event.date.unknown")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .animation(reduceMotion ? nil : .default, value: concertsBySection.map { $0.map(\.id) })
            .animation(reduceMotion ? nil : .default, value: concertsBySection.map { $0.map(\.isSaved) })
        }
        .accessibilityIdentifier("personal-plan-timeline")
    }

    @ViewBuilder
    private func connector(hasBreak: Bool) -> some View {
        if hasBreak {
            timelineRow(isPause: true) {
                Text("schedule.plan.free_time")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.leading, PlanTimelineLayout.rowInset)
                    .frame(minHeight: PlanTimelineLayout.pauseHeight)
            }
        } else {
            timelineRow { Color.clear.frame(height: PlanTimelineLayout.sectionSpacing) }
                .accessibilityHidden(true)
        }
    }

    private func scheduledConcert(_ entry: PersonalPlanTimelineEntry) -> some View {
        let conflict = entry.conflictDescription
        return VStack(spacing: 0) {
            timelineRow(
                time: entry.concert.time,
                marker: .concert(conflict: conflict != nil, recommended: !entry.concert.isSaved),
                isConcert: true
            ) {
                concert(entry.concert)
            }
            if let conflict {
                timelineRow {
                    Label {
                        Text(conflict)
                    } icon: {
                        Image(systemName: "bolt").frame(width: 18)
                    }
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, PlanTimelineLayout.rowInset)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                }
            }
        }
        .padding(.top, conflict != nil ? 4 : 0)
        .background(alignment: .leading) {
            if conflict != nil {
                HStack(spacing: 0) {
                    Color.clear.frame(width: timeWidth + PlanTimelineLayout.timelineGutter)
                    RoundedRectangle(cornerRadius: PlanTimelineLayout.cardRadius, style: .continuous)
                        .fill(Color.red.opacity(colorScheme == .dark ? 0.16 : 0.055))
                        .padding(.leading, -4)
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func timelineRow<Content: View>(
        time: String? = nil, marker: PlanTimelineMarker = .none,
        isConcert: Bool = false, isPause: Bool = false, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        PlanTimelineRow(time: time, marker: marker, backgroundColor: background, timeWidth: timeWidth,
            isConcert: isConcert, isPause: isPause, content: content)
    }

    @ViewBuilder
    private func unplacedSection(_ concerts: [PersonalPlanConcert], title: LocalizedStringKey) -> some View {
        if !concerts.isEmpty {
            Text(title)
                .font(.headline)
                .padding(.horizontal, PlanTimelineLayout.contentInset)
                .padding(.top, 24)
                .padding(.bottom, PlanTimelineLayout.sectionSpacing)
                .accessibilityAddTraits(.isHeader)
            ForEach(concerts) { item in
                concert(item).padding(.bottom, PlanTimelineLayout.sectionSpacing)
            }
        }
    }

    private func routeControl(_ routes: [PersonalPlanWalk.Route], entryID: PersonalPlanTimelineEntry.ID) -> some View {
        Group {
            if routes.count == 1, let route = routes.first {
                Button { openRoute(entryID, route.id) } label: { routeIcon }
                    .disabled(!route.isAvailable)
                    .accessibilityLabel(route.title)
            } else if !routes.isEmpty {
                Menu {
                    ForEach(routes) { route in
                        Button(route.title) { openRoute(entryID, route.id) }
                            .disabled(!route.isAvailable)
                    }
                } label: { routeIcon }
                .accessibilityLabel(Text("schedule.plan.routes"))
            }
        }
        .labelStyle(.iconOnly)
        .frame(minWidth: 44, minHeight: 44)
        .accessibilityIdentifier("personal-plan-routes-\(entryID)")
    }

    private var routeIcon: some View {
        let symbol: String
        if #available(iOS 18.0, macOS 15.0, *) {
            symbol = "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath"
        } else {
            symbol = "arrow.triangle.turn.up.right.diamond"
        }
        return PlanRouteIcon(systemImage: symbol, accent: accent, backgroundColor: controlBackground)
    }

    private var background: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    private var controlBackground: Color {
        #if os(iOS)
        Color(uiColor: .tertiarySystemFill)
        #else
        Color.primary.opacity(0.08)
        #endif
    }
}

struct PersonalPlanConcertCard<Label: View, Bookmark: View>: View {
    let concert: PersonalPlanConcert
    @ViewBuilder let label: () -> Label
    @ViewBuilder let bookmark: () -> Bookmark

    @Environment(\.festivalAccentColor) private var accent
    @ScaledMetric(relativeTo: .callout) private var statusSymbolSize = 15.0

    var body: some View {
        label()
            .padding(.trailing, PlanTimelineLayout.trailingControlSize - PlanTimelineLayout.trailingControlOffset)
            .overlay(alignment: .trailing) {
                bookmark()
                    .font(.system(size: statusSymbolSize))
                    .accessibilityIdentifier("personal-plan-save-\(concert.id)")
                    .offset(x: PlanTimelineLayout.trailingControlOffset)
            }
            .modifier(PlanRecommendationOutline(isSaved: concert.isSaved, accent: accent))
    }
}
