import Combine
import Foundation
import RudolstadtCore

@MainActor final class FriendProfilesStore: ObservableObject {
    nonisolated let objectWillChange = ObservableObjectPublisher()
    private(set) var profiles: [SharedFestivalProfile] = []
    var onWatchInputsChange: (() -> Void)?

    func restore(profiles: [SharedFestivalProfile]) {
        guard profiles != self.profiles else { return }
        self.profiles = profiles
        objectWillChange.send()
        onWatchInputsChange?()
    }

    func friendProfilesSavingEvent(_ eventID: Int) -> [SharedFestivalProfile] {
        profiles.filter { $0.saves(eventID: Int64(eventID)) }
            .sorted { $0.id.localizedStandardCompare($1.id) == .orderedAscending }
    }

    func friendArtistRatingSummary(for artistID: Int) -> FriendArtistRatingSummary? {
        let entries = profiles.compactMap { profile -> FriendArtistRatingSummary.Entry? in
            guard let rating = profile.ratingFor(artistID: Int64(artistID)) else { return nil }
            return .init(profileID: profile.id, badge: profile.badge, preference: rating.native)
        }
        .sorted { $0.profileID.localizedStandardCompare($1.profileID) == .orderedAscending }
        return entries.isEmpty ? nil : FriendArtistRatingSummary(entries: entries)
    }
}
