import SwiftUI

struct ScheduleListContent<Entry: Identifiable, Row: View>: View {
    let dated: [Entry]
    let undated: [Entry]
    var unknownTimeDateLabel: String? = nil
    let isSaved: (Entry) -> Bool
    @ViewBuilder let row: (Entry) -> Row

    @Environment(\.festivalAccentColor) private var accent
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dated.isEmpty && undated.isEmpty {
            Text("schedule.empty.description")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if #available(iOS 16.0, macOS 13.0, *) {
            list.scrollContentBackground(.hidden).background(Color.clear)
        } else {
            list.background(Color.clear)
        }
    }

    private var list: some View {
        List {
            if !dated.isEmpty {
                Section {
                    ForEach(dated) { eventRow($0) }
                } header: {
                    if let unknownTimeDateLabel {
                        Text("event.time.unknown")
                        Text(unknownTimeDateLabel)
                    }
                }
            }
            if !undated.isEmpty {
                Section("event.date.unknown") {
                    ForEach(undated) { eventRow($0) }
                }
            }
        }
        .listStyle(.plain)
    }

    private func eventRow(_ entry: Entry) -> some View {
        let verticalInset: CGFloat = dynamicTypeSize.isAccessibilitySize ? 12 : 6
        return row(entry)
            .listRowInsets(.init(top: verticalInset, leading: 16, bottom: verticalInset, trailing: 16))
            .listRowBackground(isSaved(entry) ? accent.opacity(colorScheme == .dark ? 0.24 : 0.12) : Color.clear)
    }
}
