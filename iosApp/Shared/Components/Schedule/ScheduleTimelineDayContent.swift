import SwiftUI

private let timeWidth: CGFloat = 56
private let columnSpacing: CGFloat = 4
private let timeColumnWidth = timeWidth + columnSpacing / 2
private let timelineGridLineThickness: CGFloat = 1
private let timelineStageHeaderHeight: CGFloat = 60
private let timelineTimeLabelTrailingPadding: CGFloat = 8
private let currentTimeIndicatorLabelHorizontalPadding: CGFloat = 6
private let currentTimeIndicatorLabelHeight: CGFloat = 18
private let timelineTimeLabelHeight: CGFloat = 14

private extension Color {
    static var timelineBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    static var timelineSeparator: Color {
        #if os(iOS)
            Color(uiColor: .separator)
        #else
            Color(nsColor: .separatorColor)
        #endif
    }
}

struct ScheduleTimelineDayContent<Stage: Identifiable, Entry: Identifiable, StageHeader: View, EventTile: View>: View {
    @State private var scrollState = ScheduleTimelineScrollState()
    let ticks: [ScheduleTimelineTick]
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
    let clock: ScheduleTimelineClock
    let timeLabel: (Date) -> String
    @Binding var heightPerHour: CGFloat
    @Binding var columnWidth: CGFloat
    let previousDayLabel: String?
    let nextDayLabel: String?
    let initialAtEnd: Bool
    let onShowEndTimeInformation: () -> Void
    let onDayPull: (ScheduleTimelineDayPull.Direction) -> Void
    var showsZoomMenu = true
    var emptyState = ScheduleEmptyDay()
    @ViewBuilder let stageHeader: (Stage, ScheduleTimelineStageHeading) -> StageHeader
    @ViewBuilder let eventTile: (Entry, CGFloat, CGFloat) -> EventTile

    private var stageHeaderHeight: CGFloat { stages.isEmpty ? 0 : timelineStageHeaderHeight }

    var body: some View {
        GeometryReader { geometry in
            let layout = ScheduleTimelineDayLayout(
                hours: max(CGFloat(ticks.count) / 2, 1.5),
                headerHeight: stageHeaderHeight,
                viewportHeight: geometry.size.height)
            let columns = TimelineColumns(stages: stages, width: columnWidth)
            let width = columns.layout.contentWidth(
                columnWidth: columnWidth, minimumWidth: geometry.size.width)
            ScheduleTimelineScrollView(
                scrollState: scrollState, heightPerHour: $heightPerHour,
                columnWidth: $columnWidth, horizontalLayout: columns.layout, dayLayout: layout,
                previousDayLabel: previousDayLabel, nextDayLabel: nextDayLabel,
                initialAtEnd: initialAtEnd, onDayPull: onDayPull, showsZoomMenu: showsZoomMenu && !stages.isEmpty
            ) {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    if stages.isEmpty {
                        emptyState.frame(minHeight: geometry.size.height)
                    } else {
                        Section {
                            ScheduleTimelineDayBody(
                                ticks: ticks, columns: columns, clock: clock, timeLabel: timeLabel,
                                scrollState: scrollState, width: width,
                                height: layout.bodyHeight(heightPerHour: heightPerHour),
                                viewportWidth: geometry.size.width,
                                heightPerHour: heightPerHour, eventTile: eventTile
                            )
                            .background(Color.timelineBackground)
                        } header: {
                            ScheduleTimelineStageBar(
                                columns: columns, scrollState: scrollState, width: width,
                                onShowEndTimeInformation: onShowEndTimeInformation, stageHeader: stageHeader)
                        }
                    }
                }
                .frame(width: width, alignment: .leading)
            } pullContent: { hint in
                if let hint,
                    let dayLabel = hint.direction == .previous ? previousDayLabel : nextDayLabel
                {
                    let isPrevious = hint.direction == .previous
                    pullContent(
                        hint: hint, dayLabel: dayLabel, width: width,
                        viewportSize: geometry.size, columns: columns
                    )
                    .frame(height: 0, alignment: isPrevious ? .bottom : .top)
                    .offset(
                        x: scrollState.horizontalOffset,
                        y: isPrevious
                            ? stageHeaderHeight - scrollState.topOverscroll
                            : geometry.size.height - scrollState.bottomOverscroll
                    )
                    .frame(
                        width: geometry.size.width, height: geometry.size.height,
                        alignment: .topLeading
                    )
                    .clipped()
                }
            }
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    Rectangle().fill(Color.timelineSeparator).frame(height: timelineGridLineThickness)
                    Spacer(minLength: 0)
                    Rectangle().fill(Color.timelineSeparator).frame(height: timelineGridLineThickness)
                }
                .frame(height: stageHeaderHeight)
                .opacity(stages.isEmpty ? 0 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .background(Color.timelineBackground)
    }

    private func pullContent(
        hint: ScheduleTimelineDayPull.Hint, dayLabel: String, width: CGFloat,
        viewportSize: CGSize, columns: TimelineColumns<Stage, Entry>
    ) -> some View {
        let grid = columns.separators
            .frame(width: width, height: viewportSize.height)
            .clipped()
            .mask { ScheduleTimelineSeparatorFade(topFadeHeight: 32) }
            .background(alignment: .topLeading) {
                ScheduleTimelineViewportGrid(
                    scrollState: scrollState,
                    rowCount: Int(ceil(viewportSize.height / (heightPerHour * 0.5))),
                    width: viewportSize.width, height: viewportSize.height,
                    heightPerHour: heightPerHour, topFadeHeight: 32)
            }
            .opacity(Double(hint.opacity))
            .accessibilityHidden(true)

        // Decoration follows the native scroll offset without extending the scroll bounds.
        return VStack(spacing: 0) {
            if hint.direction == .previous { grid }
            ScheduleTimelineDayPullHint(hint: hint, dayLabel: dayLabel)
                .frame(width: max(viewportSize.width - timeColumnWidth, 0))
                .offset(x: timeColumnWidth - scrollState.horizontalOffset)
                .frame(width: width, alignment: .leading)
            if hint.direction == .next { grid }
        }
        .fixedSize(horizontal: false, vertical: true)
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumn(
                ticks: [], scrollState: scrollState, heightPerHour: heightPerHour, currentTime: nil)
                .accessibilityHidden(true)
        }
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumnSeparator()
                .mask { ScheduleTimelineSeparatorFade(topFadeHeight: 32) }
                .opacity(Double(hint.opacity))
                .offset(x: -scrollState.horizontalOffset)
                .accessibilityHidden(true)
        }
        .allowsHitTesting(false)
    }
}

private struct TimelineColumns<Stage: Identifiable, Entry: Identifiable> {
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
    let width: CGFloat
    var pitch: CGFloat { width + columnSpacing }
    var layout: ScheduleTimelineHorizontalLayout {
        ScheduleTimelineHorizontalLayout(stageCount: stages.count, timeWidth: timeWidth, columnSpacing: columnSpacing)
    }

    var separators: some View {
        GeometryReader { geometry in
            Path { path in
                for index in 0...stages.count {
                    let x = timeColumnWidth + CGFloat(index) * pitch
                    path.addRect(CGRect(x: x - timelineGridLineThickness / 2, y: 0,
                                        width: timelineGridLineThickness, height: max(geometry.size.height, 0)))
                }
            }
            .fill(Color.timelineSeparator)
        }
    }
}

private struct VisibleStageColumns<Stage: Identifiable, Entry: Identifiable, Content: View>: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    let columns: TimelineColumns<Stage, Entry>
    let scrollState: ScheduleTimelineScrollState
    let topInset: CGFloat
    @ViewBuilder let content: (Int, ScheduleTimelineStageColumn<Stage, Entry>, CGRect?) -> Content

    private var renderBounds: CGRect? {
        #if os(iOS)
        guard !voiceOverEnabled, !switchControlEnabled, !scrollState.renderBounds.isNull else { return nil }
        // Scroll coordinates include the pinned header. Event positions start below it.
        return scrollState.renderBounds.offsetBy(dx: 0, dy: -topInset)
        #else
        return nil
        #endif
    }

    var body: some View {
        let bounds = renderBounds
        let visible = columns.layout.visibleColumnIndices(in: bounds, columnWidth: columns.width)
            .map { (index: $0, stage: columns.stages[$0]) }
        ForEach(visible, id: \.stage.id) { column in
            content(column.index, column.stage, bounds)
        }
    }
}

private struct ScheduleTimelineStageBar<Stage: Identifiable, Entry: Identifiable, StageHeader: View>: View {
    let columns: TimelineColumns<Stage, Entry>
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let width: CGFloat
    let onShowEndTimeInformation: () -> Void
    @ViewBuilder let stageHeader: (Stage, ScheduleTimelineStageHeading) -> StageHeader

    var body: some View {
        let height = timelineStageHeaderHeight
        ZStack(alignment: .topLeading) {
            Color.timelineBackground
            columns.separators.allowsHitTesting(false)
            VisibleStageColumns(columns: columns, scrollState: scrollState, topInset: 0) { index, stage, _ in
                stageHeader(stage.stage, ScheduleTimelineStageHeading(
                    title: stage.title, badge: stage.badge, width: columns.width, height: height))
                    .frame(width: columns.width, height: height)
                    .position(x: timeWidth + columnSpacing + CGFloat(index) * columns.pitch + columns.width / 2,
                              y: height / 2)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: height)
        .overlay(alignment: .topLeading) {
            Button(action: onShowEndTimeInformation) {
                Image(systemName: "info.circle").frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .frame(width: timeColumnWidth, height: height)
            .background(Color.timelineBackground)
            .overlay(alignment: .trailing) { ScheduleTimelineStageSeparator() }
            .offset(x: -scrollState.horizontalOffset)
            .accessibilityLabel(Text("schedule.endtimes.notice"))
            .accessibilityHint(Text("schedule.endtimes.notice.hint"))
        }
        .frame(width: width, height: height)
        .background(Color.timelineBackground)
        .offset(y: scrollState.topOverscroll)
    }
}

private struct ScheduleTimelineDayBody<Stage: Identifiable, Entry: Identifiable, EventTile: View>: View {
    let ticks: [ScheduleTimelineTick]
    let columns: TimelineColumns<Stage, Entry>
    let clock: ScheduleTimelineClock
    let timeLabel: (Date) -> String
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let width: CGFloat
    let height: CGFloat
    let viewportWidth: CGFloat
    let heightPerHour: CGFloat
    @ViewBuilder let eventTile: (Entry, CGFloat, CGFloat) -> EventTile

    var body: some View {
        Group {
            switch clock {
            case .minuteUpdates:
                TimelineView(.everyMinute) { context in
                    grid(currentTime: context.date)
                }
            case .fixed(let date):
                grid(currentTime: date)
            }
        }
        .frame(width: width, height: height)
    }

    private func grid(currentTime: Date) -> some View {
        let gridHeight = CGFloat(ticks.count) * heightPerHour * 0.5
        let position = currentTimeLinePosition(at: currentTime)
        return ZStack(alignment: .topLeading) {
            VisibleStageColumns(columns: columns, scrollState: scrollState, topInset: timelineStageHeaderHeight) {
                index, stage, bounds in
                ForEach(stage.events) { event in
                    let frame = event.frame(
                        columnIndex: index, columnWidth: columns.width, timeWidth: timeWidth,
                        columnSpacing: columnSpacing, heightPerHour: heightPerHour)
                    if bounds?.intersects(frame) != false {
                        eventTile(event.presentation, frame.width, frame.height - 2)
                            .padding(.vertical, 1)
                            .position(x: frame.midX, y: frame.midY)
                    }
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .background(alignment: .topLeading) {
            columns.separators
                .frame(height: gridHeight)
                .mask { ScheduleTimelineDayGridFade(scrollState: scrollState) }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        // Pinned overlays must remain visible beyond the content edge during rubberbanding.
        .clipped()
        .background(alignment: .topLeading) {
            ScheduleTimelineViewportGrid(
                scrollState: scrollState, rowCount: ticks.count,
                width: viewportWidth, height: gridHeight, heightPerHour: heightPerHour)
        }
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumn(
                ticks: ticks, scrollState: scrollState, heightPerHour: heightPerHour,
                currentTime: position == nil ? nil : currentTime
            )
            .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumnSeparator()
                .frame(height: gridHeight)
                .mask { ScheduleTimelineDayGridFade(scrollState: scrollState) }
                .offset(x: -scrollState.horizontalOffset)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) {
            if let position {
                ScheduleTimelineCurrentTimeLine(
                    label: timeLabel(currentTime), scrollState: scrollState,
                    width: viewportWidth,
                    heightPerHour: heightPerHour,
                    verticalPosition: position)
            }
        }
    }

    private func currentTimeLinePosition(at date: Date) -> CGFloat? {
        guard let first = ticks.first?.date, let last = ticks.last?.date,
            date >= first.addingTimeInterval(-1800), date <= last.addingTimeInterval(1800)
        else { return nil }
        return CGFloat(date.timeIntervalSince(first) / 3600) * heightPerHour
    }
}

private struct ScheduleTimelineTimeColumn: View {
    let ticks: [ScheduleTimelineTick]
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let heightPerHour: CGFloat
    let currentTime: Date?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.timelineBackground
            VStack(alignment: .leading, spacing: 0) {
                ForEach(ticks.indices, id: \.self) { index in
                    let tick = ticks[index]
                    Text(tick.label)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(.trailing, timelineTimeLabelTrailingPadding)
                        .padding(.leading, 5)
                        .frame(width: timeWidth, alignment: .trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(height: 0.5 * heightPerHour)
                        .scaledToFill()
                        .minimumScaleFactor(0.83)
                        .opacity(isObscured(tick.date) ? 0 : 1)
                }
            }
        }
        .frame(width: timeColumnWidth)
        .frame(maxHeight: .infinity, alignment: .top)
        .offset(x: -scrollState.horizontalOffset)
    }

    private func isObscured(_ time: Date) -> Bool {
        guard let obscuredTime = currentTime else { return false }

        let distanceInHours = abs(time.timeIntervalSince(obscuredTime)) / 3600
        let distanceInPoints = CGFloat(distanceInHours) * heightPerHour
        let overlapDistance = (currentTimeIndicatorLabelHeight + timelineTimeLabelHeight) / 2
        return distanceInPoints < overlapDistance
    }
}

private struct ScheduleTimelineViewportGrid: View {
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let rowCount: Int
    let width: CGFloat
    let height: CGFloat
    let heightPerHour: CGFloat
    var topFadeHeight: CGFloat? = nil

    var body: some View {
        Path { path in
            for index in 0..<rowCount {
                let y = (CGFloat(index) + 0.5) * heightPerHour * 0.5
                path.addRect(CGRect(
                    x: 0, y: y - timelineGridLineThickness / 2,
                    width: width, height: timelineGridLineThickness))
            }
        }
        .fill(Color.timelineSeparator)
        .frame(width: width, height: height, alignment: .top)
        .clipped()
        .mask {
            ScheduleTimelineSeparatorFade(
                topFadeHeight: topFadeHeight ?? min(-scrollState.topOverscroll, 32))
        }
        .offset(x: -scrollState.horizontalOffset)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ScheduleTimelineStageHeading: View {
    let title: String
    let badge: DetailStageBadgeData
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            StageNumberBadge(code: badge.code, systemImage: badge.systemImage, backgroundColor: badge.color,
                             size: 16, font: .system(size: 11, weight: .semibold))
                .monospacedDigit()

            Text(title)
                .frame(width: width)
                .frame(maxHeight: .infinity, alignment: .top)
                .font(.system(size: 10, weight: .medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 6)
        .padding(.bottom, 6)
        .frame(width: width, height: height)
        .contentShape(Rectangle())
    }
}

private struct ScheduleTimelineDayGridFade: View {
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif

    var body: some View {
        ScheduleTimelineSeparatorFade(topFadeHeight: min(-scrollState.topOverscroll, 32))
    }
}

private struct ScheduleTimelineSeparatorFade: View {
    let topFadeHeight: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: topFadeHeight)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 32)
        }
    }
}

private struct ScheduleTimelineStageSeparator: View {
    var body: some View {
        Rectangle()
            .fill(Color.timelineSeparator)
            .frame(width: timelineGridLineThickness)
    }
}

private struct ScheduleTimelineTimeColumnSeparator: View {
    var body: some View {
        HStack(spacing: 0) {
            Spacer()
                .frame(width: timeWidth)

            ScheduleTimelineStageSeparator()
                .frame(width: columnSpacing)

            Spacer()
        }
    }
}

private struct ScheduleTimelineCurrentTimeLine: View {
    let label: String
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let width: CGFloat
    let heightPerHour: CGFloat
    let verticalPosition: CGFloat

    private var lineLeadingInset: CGFloat {
        timeWidth
            - timelineTimeLabelTrailingPadding
            + currentTimeIndicatorLabelHorizontalPadding
    }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, currentTimeIndicatorLabelHorizontalPadding)
                .frame(height: currentTimeIndicatorLabelHeight)
                .background(Color.red, in: Capsule())
                .frame(width: lineLeadingInset, alignment: .trailing)

            Rectangle()
                .fill(Color.red)
                .frame(width: width - lineLeadingInset, height: 2)
        }
        .frame(height: heightPerHour * 0.5)
        .offset(x: -scrollState.horizontalOffset)
        .offset(y: verticalPosition)
        .allowsHitTesting(false)
    }
}
