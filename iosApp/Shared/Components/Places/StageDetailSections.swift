import SwiftUI

struct StageDetailDay: Identifiable {
    let id: String
    let label: String
}

struct StageDetailEventsSection<Rows: View>: View {
    let days: [StageDetailDay]
    @Binding var selectedDay: String
    let pickerLabel: Text
    @ViewBuilder let rows: () -> Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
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
            if !days.isEmpty { LazyVStack(spacing: 0) { rows() } }
        }
        .padding(.horizontal, 16)
    }
}

struct StageDetailEventSeparator: View {
    var body: some View {
        Divider().padding(.leading, 16 + FestivalListRowStyle.imageWidth + FestivalListRowStyle.columnSpacing)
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

struct StageEventRowContent<Artwork: View, Accessories: View>: View {
    let artistName: String
    let time: String
    let tag: String?
    @ViewBuilder let artwork: () -> Artwork
    @ViewBuilder let accessories: () -> Accessories
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        FestivalListRow {
            artwork()
        } content: {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: FestivalListRowStyle.twoLineSpacing) {
                    timeLabel;
                    tagLabel
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    timeLabel;
                    tagLabel
                }
            }
            FestivalListRowTitle(artistName, lineLimit: 1)
        } accessories: {
            accessories()
        }
    }

    private var timeLabel: some View {
        Text(time).font(FestivalListRowStyle.timeFont).monospacedDigit()
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1).layoutPriority(1)
    }

    @ViewBuilder private var tagLabel: some View {
        if let tag {
            Text(tag).font(FestivalListRowStyle.tagFont).foregroundStyle(.secondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
        }
    }
}

struct StageNearbySection<Rows: View>: View {
    let title: Text
    @ViewBuilder let rows: () -> Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { rows() }
        }
        .padding(16)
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
