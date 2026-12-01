import SwiftUI
#if os(iOS)
import Observation
#else
import Combine
#endif

#if os(iOS)
    @Observable
    final class ScheduleTimelineScrollState {
        private(set) var contentOffset: CGPoint = .zero
        private(set) var contentSize: CGSize = .zero
        private(set) var containerSize: CGSize = .zero
        private(set) var renderBounds: CGRect = .null

        private(set) var horizontalOffset: CGFloat = 0
        private(set) var topOverscroll: CGFloat = 0

        var bottomOverscroll: CGFloat {
            max(contentOffset.y - max(contentSize.height - containerSize.height, 0), 0)
        }

        func update(
            contentOffset: CGPoint,
            contentSize: CGSize,
            containerSize: CGSize
        ) {
            let renderBounds = ScheduleTimelineViewport.renderBounds(
                for: CGRect(origin: contentOffset, size: containerSize), retaining: self.renderBounds)
            if self.renderBounds != renderBounds {
                self.renderBounds = renderBounds
            }
            let topOverscroll = min(contentOffset.y, 0)
            if self.topOverscroll != topOverscroll {
                self.topOverscroll = topOverscroll
            }
            if horizontalOffset != -contentOffset.x {
                horizontalOffset = -contentOffset.x
            }
            if self.contentOffset != contentOffset {
                self.contentOffset = contentOffset
            }
            if self.contentSize != contentSize {
                self.contentSize = contentSize
            }
            if self.containerSize != containerSize {
                self.containerSize = containerSize
            }
        }
    }
#else
    final class ScheduleTimelineScrollState: ObservableObject {
        @Published private(set) var horizontalOffset: CGFloat = 0
        @Published private(set) var topOverscroll: CGFloat = 0
        let bottomOverscroll: CGFloat = 0

        func update(to offset: CGPoint) {
            let topOverscroll = min(-offset.y, 0)
            if self.topOverscroll != topOverscroll {
                self.topOverscroll = topOverscroll
            }
            if horizontalOffset != offset.x {
                horizontalOffset = offset.x
            }
        }
    }
#endif

struct ScheduleTimelineScrollView<Content: View, PullContent: View>: View {
    let scrollState: ScheduleTimelineScrollState
    @Binding var heightPerHour: CGFloat
    @Binding var columnWidth: CGFloat
    let horizontalLayout: ScheduleTimelineHorizontalLayout
    let dayLayout: ScheduleTimelineDayLayout
    @State private var dayPull = ScheduleTimelineDayPull()
    let previousDayLabel: String?
    let nextDayLabel: String?
    let initialAtEnd: Bool
    let onDayPull: (ScheduleTimelineDayPull.Direction) -> Void
    let showsZoomMenu: Bool
    let content: Content
    let pullContent: (ScheduleTimelineDayPull.Hint?) -> PullContent

    #if os(iOS)
        @State private var scrollPosition = ScrollPosition()
        @State private var zoomGestureSession: ScheduleTimelineZoomGestureSession?
        @State private var zoomFrameScheduler = ScheduleTimelineZoomFrameScheduler()
    #endif

    init(
        scrollState: ScheduleTimelineScrollState,
        heightPerHour: Binding<CGFloat>,
        columnWidth: Binding<CGFloat>,
        horizontalLayout: ScheduleTimelineHorizontalLayout,
        dayLayout: ScheduleTimelineDayLayout,
        previousDayLabel: String?,
        nextDayLabel: String?,
        initialAtEnd: Bool,
        onDayPull: @escaping (ScheduleTimelineDayPull.Direction) -> Void,
        showsZoomMenu: Bool,
        @ViewBuilder content: () -> Content,
        @ViewBuilder pullContent: @escaping (ScheduleTimelineDayPull.Hint?) -> PullContent
    ) {
        self.scrollState = scrollState
        self._heightPerHour = heightPerHour
        self._columnWidth = columnWidth
        self.horizontalLayout = horizontalLayout
        self.dayLayout = dayLayout
        self.previousDayLabel = previousDayLabel
        self.nextDayLabel = nextDayLabel
        self.initialAtEnd = initialAtEnd
        self.onDayPull = onDayPull
        self.showsZoomMenu = showsZoomMenu
        self.content = content()
        self.pullContent = pullContent
    }

    var body: some View {
        #if os(iOS)
            ScrollView([.horizontal, .vertical]) {
                content.disabled(zoomGestureSession != nil)
            }
            .scrollBounceBehavior(.always, axes: .vertical)
            .defaultScrollAnchor(initialAtEnd ? .bottomLeading : .topLeading, for: .initialOffset)
            .onScrollPhaseChange { old, new, context in
                if old == .interacting {
                    updateDayPull(context.geometry)
                    let direction = dayPull.end()
                    if zoomGestureSession == nil, new == .idle || new == .decelerating,
                        let direction
                    {
                        onDayPull(direction)
                    }
                }
                if new == .interacting { dayPull.begin() }
            }
            .sensoryFeedback(trigger: dayPull.hint?.isReady == true) { _, isReady in
                isReady ? .impact(weight: .heavy, intensity: 1) : nil
            }
            .scrollPosition($scrollPosition)
            .onScrollGeometryChange(
                for: ScheduleTimelineScrollMetrics.self
            ) { geometry in
                ScheduleTimelineScrollMetrics(geometry: geometry)
            } action: { _, metrics in
                scrollState.update(
                    contentOffset: metrics.contentOffset,
                    contentSize: metrics.contentSize,
                    containerSize: metrics.containerSize
                )
                if zoomGestureSession == nil {
                    dayPull.update(
                        offset: metrics.contentOffset.y,
                        maximumOffset: metrics.maximumVerticalOffset,
                        hasPreviousDay: previousDayLabel != nil, hasNextDay: nextDayLabel != nil)
                }
            }
            .scrollDisabled(zoomGestureSession != nil)
            .simultaneousGesture(spatialEventGesture)
            .toolbar {
                if showsZoomMenu {
                    if #available(iOS 27.0, *) {
                        ToolbarItem(placement: .topBarTrailing) { zoomMenu }
                            .visibilityPriority(.low)
                        ToolbarSpacer(.fixed, placement: .topBarTrailing)
                    } else {
                        ToolbarItem(placement: .secondaryAction) { zoomMenu }
                    }
                }
            }
            .onDisappear {
                zoomFrameScheduler.cancel()
                zoomGestureSession = nil
                dayPull.cancel()
            }
            .background(alignment: .topLeading) { pullContent(dayPull.hint) }
        #else
            let scroll = ScrollView([.horizontal, .vertical]) {
                content.background(
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: ScheduleTimelineScrollOffsetPreferenceKey.self,
                            value: proxy.frame(in: .named(ScheduleTimelineCoordinateSpace.name))
                                .origin)
                    })
            }
            .coordinateSpace(name: ScheduleTimelineCoordinateSpace.name)
            .onPreferenceChange(ScheduleTimelineScrollOffsetPreferenceKey.self) {
                scrollState.update(to: $0)
            }
            .background(alignment: .topLeading) { pullContent(dayPull.hint) }
            if !showsZoomMenu {
                scroll
            } else if #available(macOS 26.1, *) {
                scroll.toolbar {
                    ToolbarItem { zoomMenu }
                        .visibilityPriority(.low)
                    ToolbarSpacer(.fixed)
                }
            } else if #available(macOS 13.0, *) {
                scroll.toolbar { ToolbarItem(placement: .secondaryAction) { zoomMenu } }
            } else {
                scroll.toolbar { ToolbarItem { zoomMenu } }
            }
        #endif
    }

    private var zoomMenu: some View {
        Menu {
            ForEach(ScheduleTimelineZoomPreset.allCases, id: \.self) { preset in
                Button {
                    applyZoomPreset(preset)
                } label: {
                    if preset.matches(heightPerHour: heightPerHour, columnWidth: columnWidth) {
                        Label(LocalizedStringKey(preset.titleKey), systemImage: "checkmark")
                    } else {
                        Text(LocalizedStringKey(preset.titleKey))
                    }
                }
            }
        } label: {
            Label("schedule.zoom.title", systemImage: "plus.magnifyingglass")
        }
        .labelStyle(.iconOnly)
        .accessibilityIdentifier("schedule-zoom-menu")
    }

    private func applyZoomPreset(_ preset: ScheduleTimelineZoomPreset) {
        #if os(iOS)
            zoomFrameScheduler.cancel()
            zoomGestureSession = nil
            dayPull.cancel()
            let anchor = CGPoint(
                x: scrollState.containerSize.width / 2,
                y: scrollState.containerSize.height / 2
            )
            let session = makeZoomSession(anchorViewportPoint: anchor)
            applyZoom(
                magnification: ScheduleTimelineZoomMagnification(
                    horizontal: preset.columnWidth / columnWidth,
                    vertical: preset.heightPerHour / heightPerHour
                ),
                centroid: anchor,
                session: session
            )
        #else
            heightPerHour = preset.heightPerHour
            columnWidth = preset.columnWidth
        #endif
    }

    #if os(iOS)
        private func updateDayPull(_ geometry: ScrollGeometry) {
            guard zoomGestureSession == nil else {
                dayPull.cancel()
                return
            }
            let metrics = ScheduleTimelineScrollMetrics(geometry: geometry)
            dayPull.update(
                offset: metrics.contentOffset.y,
                maximumOffset: metrics.maximumVerticalOffset,
                hasPreviousDay: previousDayLabel != nil, hasNextDay: nextDayLabel != nil)
        }

        private var spatialEventGesture: some Gesture {
            SpatialEventGesture()
                .onChanged(handleSpatialEvents)
                .onEnded { _ in finishZoom() }
        }

        private func handleSpatialEvents(_ events: SpatialEventCollection) {
            let activeTouches = events.filter {
                $0.kind == .touch && $0.phase == .active
            }
            guard activeTouches.count == 2 else {
                if zoomGestureSession != nil {
                    finishZoom()
                }
                if activeTouches.count == 1, let touch = activeTouches.first {
                    dayPull.moveTouch(to: touch.location.y)
                }
                return
            }

            dayPull.cancel()
            let touchPoints = activeTouches.map(\.location)
            guard
                let touchGeometry = ScheduleTimelineZoomTouchGeometry(
                    firstTouch: touchPoints[0],
                    secondTouch: touchPoints[1]
                )
            else { return }

            let gestureSession =
                zoomGestureSession
                ?? ScheduleTimelineZoomGestureSession(
                    zoomSession: makeZoomSession(
                        anchorViewportPoint: touchGeometry.centroid
                    ),
                    initialTouchGeometry: touchGeometry
                )
            if zoomGestureSession == nil { zoomGestureSession = gestureSession }
            let magnification = touchGeometry.magnification(
                relativeTo: gestureSession.initialTouchGeometry
            )

            zoomFrameScheduler.submit {
                applyZoom(
                    magnification: magnification,
                    centroid: touchGeometry.centroid,
                    session: gestureSession.zoomSession
                )
            }
        }

        private func finishZoom() {
            guard zoomGestureSession != nil else { return }

            zoomFrameScheduler.finish {
                zoomGestureSession = nil
            }
        }

        private func applyZoom(
            magnification: ScheduleTimelineZoomMagnification,
            centroid: CGPoint,
            session: ScheduleTimelineZoomSession
        ) {
            let update = session.update(
                for: magnification,
                anchorViewportPoint: centroid
            )
            let current = ScheduleTimelineZoomUpdate(
                heightPerHour: heightPerHour,
                columnWidth: columnWidth,
                contentOffset: scrollState.contentOffset
            )
            guard
                zoomFrameScheduler.shouldApply(
                    update,
                    relativeTo: current
                )
            else {
                return
            }

            var transaction = Transaction(animation: nil)
            transaction.scrollContentOffsetAdjustmentBehavior = .disabled
            withTransaction(transaction) {
                heightPerHour = update.heightPerHour
                columnWidth = update.columnWidth
                scrollPosition.scrollTo(point: update.contentOffset)
            }
        }

        private func makeZoomSession(
            anchorViewportPoint: CGPoint
        ) -> ScheduleTimelineZoomSession {
            let containerWidth = max(scrollState.containerSize.width, 1)
            let containerHeight = max(scrollState.containerSize.height, 1)
            let containerSize = CGSize(
                width: containerWidth,
                height: containerHeight
            )
            let contentSize = CGSize(
                width: max(scrollState.contentSize.width, containerWidth),
                height: max(scrollState.contentSize.height, containerHeight)
            )
            let clampedAnchorPoint = CGPoint(
                x: min(
                    max(anchorViewportPoint.x, 0),
                    containerSize.width
                ),
                y: min(
                    max(anchorViewportPoint.y, 0),
                    containerSize.height
                )
            )
            let contentOffset = CGPoint(
                x: max(scrollState.contentOffset.x, 0),
                y: max(scrollState.contentOffset.y, 0)
            )

            return ScheduleTimelineZoomSession(
                baseHeightPerHour: heightPerHour,
                baseColumnWidth: columnWidth,
                contentOffset: contentOffset,
                contentSize: contentSize,
                containerSize: containerSize,
                anchorViewportPoint: clampedAnchorPoint,
                timelineFixedTop: 0,
                horizontalLayout: horizontalLayout,
                verticalLayout: dayLayout
            )
        }
    #endif
}

#if os(iOS)
    private struct ScheduleTimelineZoomGestureSession {
        let zoomSession: ScheduleTimelineZoomSession
        let initialTouchGeometry: ScheduleTimelineZoomTouchGeometry
    }

    struct ScheduleTimelineScrollMetrics: Equatable {
        let contentOffset: CGPoint
        let contentSize: CGSize
        let containerSize: CGSize

        var maximumVerticalOffset: CGFloat {
            // SwiftUI's containerSize already excludes its content insets.
            max(contentSize.height - containerSize.height, 0)
        }

        init(geometry: ScrollGeometry) {
            contentOffset = CGPoint(
                x: geometry.contentOffset.x + geometry.contentInsets.leading,
                y: geometry.contentOffset.y + geometry.contentInsets.top)
            contentSize = geometry.contentSize
            containerSize = geometry.containerSize
        }
    }
#endif

#if !os(iOS)
    private enum ScheduleTimelineCoordinateSpace {
        static let name = "scheduleTimelineScrollView"
    }

    private struct ScheduleTimelineScrollOffsetPreferenceKey: PreferenceKey {
        static var defaultValue: CGPoint = .zero

        static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) {
            value = nextValue()
        }
    }
#endif
