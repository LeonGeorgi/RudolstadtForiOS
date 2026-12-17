import SwiftUI

struct ScheduleScreenDay: Identifiable {
    let id: String
    let shortLabel: String
    let label: String
}

struct ScheduleScreenContent<Content: View, PlanLink: View, DisplayControl: View, FilterControl: View>: View {
    let days: [ScheduleScreenDay]
    @Binding var selectedDay: String?
    let isPersonalPlan: Bool
    let showsDayTabs: Bool
    var showsFilterControl: Bool = true
    @ViewBuilder let content: () -> Content
    @ViewBuilder let planLink: () -> PlanLink
    @ViewBuilder let displayControl: () -> DisplayControl
    @ViewBuilder let filterControl: () -> FilterControl

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var dayTabSize: CGFloat = 48

    var body: some View {
        GeometryReader { geometry in
            content()
                .safeAreaInset(edge: .top, spacing: 0) {
                    if isPersonalPlan, !days.isEmpty {
                        dayPicker(shortLabels: true)
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .padding(.horizontal, 16)
                            .padding(.bottom, 7)
                            .background(.bar)
                    }
                }
                .accessibilityIdentifier(isPersonalPlan ? "schedule-personal-plan-screen" : "schedule-screen")
                .navigationTitle(title)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar(availableWidth: geometry.size.width) }
                #else
                .toolbar { desktopToolbar }
                #endif
        }
    }

    private var title: Text {
        if isPersonalPlan { return Text("schedule.plan.title") }
        if showsDayTabs, !days.isEmpty { return Text("") }
        return days.first { $0.id == selectedDay }.map { Text($0.label) } ?? Text("schedule.title")
    }

    private func dayPicker(shortLabels: Bool) -> some View {
        Picker("schedule.day.picker", selection: $selectedDay) {
            ForEach(days) { day in
                Text(shortLabels ? day.shortLabel : day.label)
                    .accessibilityLabel(day.label)
                    .tag(Optional(day.id))
            }
        }
        .accessibilityIdentifier("schedule-day-picker")
    }

    #if os(iOS)
    private func toolbarDayPicker(availableWidth: CGFloat) -> some View {
        let tabsWidth = CGFloat(days.count) * dayTabSize
        let fitsTabs = tabsWidth + 2 * dayTabSize + 32 <= availableWidth
        return ViewThatFits(in: .horizontal) {
            dayPicker(shortLabels: true)
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(minWidth: tabsWidth)
                .fixedSize(horizontal: true, vertical: false)

            dayPicker(shortLabels: false)
                .pickerStyle(.menu)
                .labelsHidden()
        }
        // Reserve room for the plan and overflow buttons when the tabs fit.
        .frame(minWidth: fitsTabs ? tabsWidth : nil)
    }

    @ToolbarContentBuilder
    private func toolbar(availableWidth: CGFloat) -> some ToolbarContent {
        if !isPersonalPlan {
            ToolbarItem(placement: .topBarLeading) {
                planLink()
                    .labelStyle(.iconOnly)
                    .accessibilityIdentifier("schedule-personal-plan")
            }
        }

        if !isPersonalPlan, !days.isEmpty {
            if showsDayTabs {
                if #available(iOS 27.0, *) {
                    ToolbarItem(placement: .topBarLeading) {
                        toolbarDayPicker(availableWidth: availableWidth)
                    }
                    .sharedBackgroundVisibility(.hidden)
                    .visibilityPriority(.high)
                } else {
                    ToolbarItem(placement: .principal) {
                        toolbarDayPicker(availableWidth: availableWidth)
                    }
                }
            } else {
                ToolbarTitleMenu { dayPicker(shortLabels: false) }
            }
        }

        if !isPersonalPlan && !dynamicTypeSize.isAccessibilitySize {
            scheduleAction { displayControl() }
        }

        if showsFilterControl {
            scheduleAction(prioritizeVisibility: true) { filterControl() }
        }
    }

    @ToolbarContentBuilder
    private func scheduleAction<Action: View>(
        prioritizeVisibility: Bool = false,
        @ViewBuilder content: () -> Action
    ) -> some ToolbarContent {
        if #available(iOS 27.0, *), !isPersonalPlan {
            ToolbarItem(placement: .topBarTrailing, content: content)
                .visibilityPriority(prioritizeVisibility ? .high : .low)
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        } else if !isPersonalPlan {
            ToolbarItem(placement: .secondaryAction, content: content)
        } else {
            ToolbarItem(placement: .topBarTrailing, content: content)
        }
    }
    #else
    @ToolbarContentBuilder
    private var desktopToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            if !isPersonalPlan {
                planLink()
                    .labelStyle(.iconOnly)
                    .accessibilityIdentifier("schedule-personal-plan")
            }
        }
        ToolbarItem(placement: .principal) {
            if !isPersonalPlan, !days.isEmpty {
                if showsDayTabs {
                    dayPicker(shortLabels: true).pickerStyle(.segmented).labelsHidden()
                } else {
                    dayPicker(shortLabels: false).pickerStyle(.menu).labelsHidden()
                }
            }
        }
        ToolbarItem(placement: .primaryAction) {
            HStack {
                if !isPersonalPlan && !dynamicTypeSize.isAccessibilitySize { displayControl() }
                if showsFilterControl { filterControl() }
            }
        }
    }
    #endif
}

struct ScheduleDisplayControl: View {
    let showsTimeline: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if showsTimeline {
                Label("schedule.list.button", systemImage: "list.bullet")
            } else {
                Label("schedule.timeline.button", systemImage: "calendar.day.timeline.left")
            }
        }
        .labelStyle(.iconOnly)
    }
}

struct ScheduleFilterControl<Options: View>: View {
    let isActive: Bool
    @ViewBuilder let options: () -> Options

    var body: some View {
        Menu(content: options) {
            Label {
                Text("filter.button")
            } icon: {
                FilterToolbarIcon(isActive: isActive)
            }
        }
        .labelStyle(.iconOnly)
        .accessibilityLabel(Text("filter.button"))
    }
}

struct PersonalPlanRecommendationsButton: View {
    @Binding var isOn: Bool
    @Environment(\.festivalAccentColor) private var accent

    private var labelKey: LocalizedStringKey {
        isOn ? "schedule.plan.hide_recommendations" : "schedule.plan.show_recommendations"
    }

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            if isOn {
                ZStack {
                    Circle().fill(accent).frame(width: 26, height: 26)
                    Image(systemName: "sparkles")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
            } else {
                Image(systemName: "sparkles")
                    .foregroundStyle(.primary)
            }
        }
        .accessibilityLabel(Text(labelKey))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("personal-plan-show-recommendations")
        .help(Text(labelKey))
    }
}

struct ScheduleBookmarkUndoBar: View {
    let title: String
    let time: String
    let undo: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) { controls }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 8)
            } else {
                HStack(spacing: 12) { controls }
                    .padding(.horizontal)
                    .padding(.vertical, 6)
            }
        }
        .background(.bar)
        .onAppear { focused = true }
    }

    @ViewBuilder private var controls: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold))
            Text("schedule.removed \(time)").font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityFocused($focused)
        Button("schedule.undo", action: undo)
            .font(.headline)
            .frame(minHeight: 44)
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityIdentifier("schedule-undo-removal")
    }
}

struct ScheduleEmptyDay: View {
    var dayName: String? = nil
    var hasOtherDays = false
    var clearFilters: (() -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            if let clearFilters {
                Text("schedule.empty.filtered").font(.headline)
                Button("filter.clear", action: clearFilters).frame(minHeight: 44)
            } else {
                if let dayName {
                    Text("schedule.empty.day \(dayName)").font(.headline)
                } else {
                    Text("schedule.empty.description").font(.headline)
                }
                if hasOtherDays {
                    Text("schedule.empty.change_day").foregroundStyle(.secondary)
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
