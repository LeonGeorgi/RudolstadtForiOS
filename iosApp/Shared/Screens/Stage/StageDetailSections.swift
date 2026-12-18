import SwiftUI

struct StageDetailDay: Identifiable {
    let id: String
    let label: String
}

struct StageDayPicker: View {
    let days: [StageDetailDay]
    @Binding var selectedDay: String
    let pickerLabel: Text

    var body: some View {
        if days.count > 1 {
            Picker(selection: $selectedDay) {
                ForEach(days) { day in Text(day.label).tag(day.id) }
            } label: {
                pickerLabel
            }
            .pickerStyle(.segmented)
        } else if let day = days.first, !day.id.isEmpty {
            Text(day.label).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct StageDetailEventRow<Content: View>: View {
    let isHighlighted: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        content().padding(.horizontal, 16).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isHighlighted ? Color.rudolstadt.opacity(0.12) : Color.clear)
            .contentShape(Rectangle())
    }
}

struct StageNearbyRow<Badge: View>: View {
    let title: String
    let walkTimeAndDistance: String
    @ViewBuilder let badge: () -> Badge
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            badge()
            VStack(alignment: .leading, spacing: 2) {
                Text(title).lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                Text(walkTimeAndDistance).font(.caption).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10).contentShape(Rectangle()).accessibilityElement(children: .combine)
    }
}
