import SwiftUI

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
    @ViewBuilder let stageHeader: (Stage, ScheduleTimelineStageHeading) -> StageHeader
    @ViewBuilder let eventTile: (Entry, CGFloat, CGFloat) -> EventTile

    private let timeWidth: CGFloat = 56
    private let columnSpacing: CGFloat = 4
    private let stageHeaderHeight = timelineStageHeaderHeight

    var body: some View {
        GeometryReader { geometry in
            let layout = ScheduleTimelineDayLayout(
                hours: max(CGFloat(ticks.count) / 2, 1.5),
                headerHeight: stageHeaderHeight,
                viewportHeight: geometry.size.height)
            let horizontalLayout = ScheduleTimelineHorizontalLayout(
                stageCount: stages.count,
                timeWidth: timeWidth, columnSpacing: columnSpacing)
            let width = horizontalLayout.contentWidth(
                columnWidth: columnWidth, minimumWidth: geometry.size.width)
            ScheduleTimelineScrollView(
                scrollState: scrollState, heightPerHour: $heightPerHour,
                columnWidth: $columnWidth, horizontalLayout: horizontalLayout, dayLayout: layout,
                previousDayLabel: previousDayLabel, nextDayLabel: nextDayLabel,
                initialAtEnd: initialAtEnd, onDayPull: onDayPull, showsZoomMenu: showsZoomMenu
            ) {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        ScheduleTimelineDayBody(
                            ticks: ticks, stages: stages, clock: clock, timeLabel: timeLabel,
                            scrollState: scrollState, width: width,
                            height: layout.bodyHeight(heightPerHour: heightPerHour),
                            viewportWidth: geometry.size.width, columnWidth: columnWidth,
                            timeWidth: timeWidth, columnSpacing: columnSpacing,
                            heightPerHour: heightPerHour, eventTile: eventTile
                        )
                        .background(Color.timelineBackground)
                    } header: {
                        ScheduleTimelineStageBar(
                            stages: stages, scrollState: scrollState,
                            width: width, columnWidth: columnWidth, timeWidth: timeWidth,
                            columnSpacing: columnSpacing, height: stageHeaderHeight,
                            onShowEndTimeInformation: onShowEndTimeInformation, stageHeader: stageHeader)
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
                        viewportSize: geometry.size, stageCount: stages.count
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
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .background(Color.timelineBackground)
    }

    private func pullContent(
        hint: ScheduleTimelineDayPull.Hint, dayLabel: String, width: CGFloat,
        viewportSize: CGSize, stageCount: Int
    ) -> some View {
        let timeColumnWidth = timeWidth + columnSpacing / 2
        let grid = ScheduleTimelineStageSeparatorGrid(
            stageCount: stageCount, columnWidth: columnWidth, timeWidth: timeWidth,
            topPadding: 0, columnSpacing: columnSpacing, horizontalOffset: 0)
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
                ticks: [], scrollState: scrollState,
                width: timeColumnWidth, timeWidth: timeWidth,
                topPadding: 0, heightPerHour: heightPerHour, currentTime: nil)
                .accessibilityHidden(true)
        }
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumnSeparator(
                timeWidth: timeWidth, columnSpacing: columnSpacing
            )
            .mask { ScheduleTimelineSeparatorFade(topFadeHeight: 32) }
            .opacity(Double(hint.opacity))
            .offset(x: -scrollState.horizontalOffset)
            .accessibilityHidden(true)
        }
        .allowsHitTesting(false)
    }
}

private struct ScheduleTimelineStageBar<Stage: Identifiable, Entry: Identifiable, StageHeader: View>: View {
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let width: CGFloat
    let columnWidth: CGFloat
    let timeWidth: CGFloat
    let columnSpacing: CGFloat
    let height: CGFloat
    let onShowEndTimeInformation: () -> Void
    @ViewBuilder let stageHeader: (Stage, ScheduleTimelineStageHeading) -> StageHeader

    var body: some View {
        ScheduleTimelineStageHeaders(
            stages: stages, scrollState: scrollState, columnWidth: columnWidth,
            timeWidth: timeWidth, stageHeaderHeight: height, columnSpacing: columnSpacing,
            stageHeader: stageHeader
        )
        .overlay(alignment: .topLeading) {
            Button(action: onShowEndTimeInformation) {
                Image(systemName: "info.circle").frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .frame(width: timeWidth + columnSpacing / 2, height: height)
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
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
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
    let columnWidth: CGFloat
    let timeWidth: CGFloat
    let columnSpacing: CGFloat
    let heightPerHour: CGFloat
    @ViewBuilder let eventTile: (Entry, CGFloat, CGFloat) -> EventTile

    var body: some View {
        if stages.isEmpty {
            Text("schedule.empty.description")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(width: viewportWidth, height: height)
                .offset(x: -scrollState.horizontalOffset)
                .frame(width: width, alignment: .leading)
        } else {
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
    }

    private func grid(currentTime: Date) -> some View {
        let gridHeight = CGFloat(ticks.count) * heightPerHour * 0.5
        let position = currentTimeLinePosition(at: currentTime)
        return ScheduleTimelineEventCanvas(
            stages: stages,
            scrollState: scrollState,
            size: CGSize(width: width, height: height), columnWidth: columnWidth,
            timeWidth: timeWidth,
            columnSpacing: columnSpacing, heightPerHour: heightPerHour, eventTile: eventTile
        )
        .background(alignment: .topLeading) {
            ScheduleTimelineStageSeparatorGrid(
                stageCount: stages.count, columnWidth: columnWidth, timeWidth: timeWidth,
                topPadding: 0, columnSpacing: columnSpacing, horizontalOffset: 0
            )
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
                ticks: ticks,
                scrollState: scrollState,
                width: timeWidth + columnSpacing / 2, timeWidth: timeWidth,
                topPadding: 0, heightPerHour: heightPerHour,
                currentTime: position == nil ? nil : currentTime
            )
            .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) {
            ScheduleTimelineTimeColumnSeparator(
                timeWidth: timeWidth, columnSpacing: columnSpacing
            )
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
                    timeWidth: timeWidth, heightPerHour: heightPerHour,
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

private struct ScheduleTimelineEventCanvas<Stage: Identifiable, Entry: Identifiable, EventTile: View>: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
    let scrollState: ScheduleTimelineScrollState
    let size: CGSize
    let columnWidth: CGFloat
    let timeWidth: CGFloat
    let columnSpacing: CGFloat
    let heightPerHour: CGFloat
    @ViewBuilder let eventTile: (Entry, CGFloat, CGFloat) -> EventTile

    private var renderBounds: CGRect? {
        #if os(iOS)
            guard !voiceOverEnabled, !switchControlEnabled, !scrollState.renderBounds.isNull else {
                return nil
            }
            // Scroll metrics include the fixed stage bar; event positions start below it.
            return scrollState.renderBounds.offsetBy(dx: 0, dy: -timelineStageHeaderHeight)
        #else
            return nil
        #endif
    }

    var body: some View {
        let bounds = renderBounds
        let layout = ScheduleTimelineHorizontalLayout(
            stageCount: stages.count, timeWidth: timeWidth, columnSpacing: columnSpacing)
        let columns = layout.visibleColumnIndices(in: bounds, columnWidth: columnWidth)
            .map { (index: $0, stage: stages[$0]) }
        ZStack(alignment: .topLeading) {
            ForEach(columns, id: \.stage.id) { column in
                ForEach(column.stage.events) { event in
                    let frame = event.frame(
                        columnIndex: column.index, columnWidth: columnWidth,
                        timeWidth: timeWidth, columnSpacing: columnSpacing,
                        heightPerHour: heightPerHour)
                    if bounds?.intersects(frame) != false {
                        eventTile(event.presentation, frame.width, frame.height - 2)
                        .padding(.vertical, 1)
                        .position(x: frame.midX, y: frame.midY)
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}

private struct ScheduleTimelineTimeColumn: View {
    let ticks: [ScheduleTimelineTick]
    #if os(iOS)
        let scrollState: ScheduleTimelineScrollState
    #else
        @ObservedObject var scrollState: ScheduleTimelineScrollState
    #endif
    let width: CGFloat
    let timeWidth: CGFloat
    let topPadding: CGFloat
    let heightPerHour: CGFloat
    let currentTime: Date?

    var body: some View {
        content(obscuredTime: currentTime)
            .frame(width: width)
            .frame(maxHeight: .infinity, alignment: .top)
            .offset(x: -scrollState.horizontalOffset)
    }

    private func content(obscuredTime: Date?) -> some View {
        ZStack(alignment: .topLeading) {
            Color.timelineBackground

            VStack(alignment: .leading, spacing: 0) {
                Spacer()
                    .frame(height: topPadding)

                ForEach(ticks.indices, id: \.self) { index in
                    let tick = ticks[index]
                    Text(tick.label)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(
                            .trailing,
                            timelineTimeLabelTrailingPadding
                        )
                        .padding(.leading, 5)
                        .frame(
                            width: timeWidth,
                            alignment: .trailing
                        )
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(height: 0.5 * heightPerHour)
                        .scaledToFill()
                        .minimumScaleFactor(0.83)
                        .opacity(
                            isObscured(tick.date, by: obscuredTime) ? 0 : 1
                        )
                }
            }
        }
    }

    private func isObscured(_ time: Date, by obscuredTime: Date?) -> Bool {
        guard let obscuredTime else { return false }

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

private struct ScheduleTimelineStageHeaders<Stage: Identifiable, Entry: Identifiable, StageHeader: View>: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    let stages: [ScheduleTimelineStageColumn<Stage, Entry>]
    let scrollState: ScheduleTimelineScrollState
    let columnWidth: CGFloat
    let timeWidth: CGFloat
    let stageHeaderHeight: CGFloat
    let columnSpacing: CGFloat
    @ViewBuilder let stageHeader: (Stage, ScheduleTimelineStageHeading) -> StageHeader

    private var renderBounds: CGRect? {
        #if os(iOS)
            guard !voiceOverEnabled, !switchControlEnabled, !scrollState.renderBounds.isNull else {
                return nil
            }
            return scrollState.renderBounds
        #else
            return nil
        #endif
    }

    var body: some View {
        let layout = ScheduleTimelineHorizontalLayout(
            stageCount: stages.count, timeWidth: timeWidth, columnSpacing: columnSpacing)
        let columns = layout.visibleColumnIndices(in: renderBounds, columnWidth: columnWidth)
            .map { (index: $0, stage: stages[$0]) }
        ZStack(alignment: .topLeading) {
            Color.timelineBackground

            ScheduleTimelineStageSeparatorGrid(
                stageCount: stages.count,
                columnWidth: columnWidth,
                timeWidth: timeWidth,
                topPadding: 0,
                columnSpacing: columnSpacing,
                horizontalOffset: 0
            )
            .allowsHitTesting(false)

            ForEach(columns, id: \.stage.id) { column in
                stageHeader(column.stage.stage, ScheduleTimelineStageHeading(
                    title: column.stage.title, badge: column.stage.badge,
                    width: columnWidth, height: stageHeaderHeight))
                .frame(width: columnWidth, height: stageHeaderHeight)
                .position(
                    x: timeWidth + columnSpacing
                        + CGFloat(column.index) * (columnWidth + columnSpacing) + columnWidth / 2,
                    y: stageHeaderHeight / 2)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: stageHeaderHeight)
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

private struct ScheduleTimelineStageSeparatorGrid: View {
    let stageCount: Int
    let columnWidth: CGFloat
    let timeWidth: CGFloat
    let topPadding: CGFloat
    let columnSpacing: CGFloat
    let horizontalOffset: CGFloat

    var body: some View {
        GeometryReader { geometry in
            let separatorHeight = max(
                geometry.size.height - topPadding,
                0
            )

            Path { path in
                for index in 0...stageCount {
                    let x = timeWidth + columnSpacing / 2
                        + CGFloat(index) * (columnWidth + columnSpacing) + horizontalOffset
                    path.addRect(CGRect(
                        x: x - timelineGridLineThickness / 2, y: topPadding,
                        width: timelineGridLineThickness, height: separatorHeight))
                }
            }
            .fill(Color.timelineSeparator)
        }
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
    let timeWidth: CGFloat
    let columnSpacing: CGFloat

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
    let timeWidth: CGFloat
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
                .padding(
                    .horizontal,
                    currentTimeIndicatorLabelHorizontalPadding
                )
                .frame(
                    height: currentTimeIndicatorLabelHeight
                )
                .background(Color.red, in: Capsule())
                .frame(width: lineLeadingInset, alignment: .trailing)

            Rectangle()
                .fill(Color.red)
                .frame(
                    width: width - lineLeadingInset,
                    height: 2
                )
        }
        .frame(height: heightPerHour * 0.5)
        .offset(x: -scrollState.horizontalOffset)
        .offset(y: verticalPosition)
        .allowsHitTesting(false)
    }
}
