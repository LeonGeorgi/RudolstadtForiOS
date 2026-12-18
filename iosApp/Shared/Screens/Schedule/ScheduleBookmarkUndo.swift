import RudolstadtCore
import SwiftUI

extension ScheduleFilter {
    func canHideAfterRemoval(artistRating: Int) -> Bool {
        self == .saved || self == .optimal || (self == .interesting && artistRating <= 0)
    }
}

struct ScheduleBookmarkRemoval: Identifiable {
    let id = UUID()
    let event: Event
    private let storeID: ObjectIdentifier
    private let ownerID: String?

    @MainActor init(event: Event, profile: FestivalProfileStore) {
        self.event = event
        storeID = ObjectIdentifier(profile)
        ownerID = profile.activeOwnerID
    }

    @MainActor func canRestore(in profile: FestivalProfileStore) -> Bool {
        storeID == ObjectIdentifier(profile) && ownerID == profile.activeOwnerID
            && profile.userDataPolicy.savedEvents == .editable && !profile.isEventSaved(event.id)
    }

    @MainActor func restore(in profile: FestivalProfileStore) {
        guard canRestore(in: profile) else { return }
        profile.toggleSavedEvent(event)
    }
}

struct ScheduleBookmarkContext {
    let filter: ScheduleFilter
    @Binding var removal: ScheduleBookmarkRemoval?

    @MainActor func rememberRemoval(_ event: Event, in profile: FestivalProfileStore) {
        guard filter.canHideAfterRemoval(artistRating: profile.rating(for: event.artist.id)) else { return }
        removal = ScheduleBookmarkRemoval(event: event, profile: profile)
    }
}

struct ScheduleBookmarkUndo: ViewModifier {
    let filter: ScheduleFilter
    @EnvironmentObject private var profile: FestivalProfileStore
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var removal: ScheduleBookmarkRemoval?

    func body(content: Content) -> some View {
        content.environment(
            \.scheduleBookmarkContext, ScheduleBookmarkContext(filter: filter, removal: $removal)
        )
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // A synced profile may publish the result after the tap.
            if let removal, removal.canRestore(in: profile) {
                let event = removal.event
                let time =
                    event.knownDate == nil
                    ? event.timeAsString : "\(event.shortWeekDay), \(event.timeAsString)"
                ScheduleBookmarkUndoBar(title: event.artist.formattedName, time: time) {
                    removal.restore(in: profile)
                    self.removal = nil
                }
                .task(id: voiceOver) {
                    guard !voiceOver else { return }
                    do { try await Task.sleep(for: .seconds(8)) } catch { return }
                    if self.removal?.id == removal.id { self.removal = nil }
                }
                .onDisappear { if self.removal?.id == removal.id { self.removal = nil } }.id(removal.id)
            }
        }
        .onChange(of: profile.activeOwnerID) { removal = nil }.onChange(of: filter) { removal = nil }
    }
}

private struct ScheduleBookmarkUndoBar: View {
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
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.top, 8)
            } else {
                HStack(spacing: 12) { controls }.padding(.horizontal).padding(.vertical, 6)
            }
        }
        .background(.bar).onAppear { focused = true }
    }

    @ViewBuilder private var controls: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold))
            Text("schedule.removed \(time)").font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
        .accessibilityFocused($focused)
        Button("schedule.undo", action: undo).font(.headline).frame(minHeight: 44)
            .fixedSize(horizontal: true, vertical: false).accessibilityIdentifier("schedule-undo-removal")
    }
}
