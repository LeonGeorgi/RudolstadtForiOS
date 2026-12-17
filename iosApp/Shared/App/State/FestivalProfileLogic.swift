import Foundation
import CryptoKit
import RudolstadtCore

/// Existing JSON representation, including Foundation's Date encoding, stays at the storage boundary.
struct CachedProfileChangeVersion: Codable, Equatable, Sendable {
    let modifiedAt: Date
    let changeID: String
    init(_ value: ProfileVersion) {
        modifiedAt = Date(timeIntervalSince1970: (value.modifiedAt * 1_000).rounded() / 1_000)
        changeID = value.changeID
    }

    var core: ProfileVersion {
        ProfileVersion(modifiedAt: modifiedAt.timeIntervalSince1970, changeID: changeID)
    }
}

private func profileContentHash(_ value: String) -> String {
    SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
}

extension ProfileMutation {
    static func updateBadge(name: String, hue: Double) -> ProfileMutation {
        ProfileMutation.UpdateBadge(
            name: FestivalProfileBadge.normalizedName(name) ?? "", hue: FestivalProfileBadge.resolvedHue(hue))
    }
}

enum FestivalProfileSyncRecord: Codable, Equatable, Hashable, Sendable {
    case profile
    case savedEvent(eventID: Int)
    case artistPreference(artistID: Int)
    case artistNote(artistID: Int)

    var key: String {
        switch self {
        case .profile: return "profile"
        case .savedEvent(let id): return "event:\(id)"
        case .artistPreference(let id): return "rating:\(id)"
        case .artistNote(let id): return "note:\(id)"
        }
    }

    init?(key: String) {
        if key == "profile" { self = .profile; return }
        let parts = key.split(separator: ":")
        guard parts.count == 2, let id = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "event": self = .savedEvent(eventID: id)
        case "rating": self = .artistPreference(artistID: id)
        case "note": self = .artistNote(artistID: id)
        default: return nil
        }
    }

}

extension CachedOwnerFestivalProfile {
    var domainProfile: PersonalProfile {
        PersonalProfile(
            badgeName: badgeName, badgeHue: FestivalProfileBadge.resolvedHue(badgeHue),
            savedEventIDs: KotlinCore.ids(savedEventIDs),
            artistPreferences: artistPreferences.map(\.core), artistNotes: artistNotes.map(\.core))
    }
    mutating func applyDomainProfile(_ profile: PersonalProfile) {
        badgeName = profile.badgeName; badgeHue = profile.badgeHue
        savedEventIDs = profile.savedEventIDs.map(\.intValue)
        artistPreferences = profile.artistPreferences.map(\.native)
        artistNotes = profile.artistNotes.map {
            FestivalArtistNote(artistID: Int($0.artistID), noteText: $0.noteText)
        }
    }
    var domainChanges: [ProfileRecordChange] {
        ProfileRecords.shared.changes(
            profile: domainProfile,
            versions: (changeVersions ?? [:]).map {
                ProfileRecordVersion(key: $0.key, version: $0.value.core)
            },
            legacyDate: Date.distantPast.timeIntervalSince1970, hash: profileContentHash)
    }
}
extension CachedSharedFestivalProfile {
    var domain: SharedProfile {
        SharedProfile(
            id: id, title: title, ownerName: ownerName, badgeName: badgeName,
            badgeHue: badgeHue,
            festivalYear: festivalYear, savedEventIDs: savedEventIDs,
            artistPreferences: artistPreferences
        ).ordered()
    }
    init(_ value: SharedProfile) {
        self.init(
            id: value.profileID, title: value.title, ownerName: value.ownerName,
            badgeName: value.badgeName,
            badgeHue: value.badgeHue, festivalYear: Int(value.year),
            savedEventIDs: value.saved.map(\.intValue),
            artistPreferences: value.preferences.map(\.native)
        )
    }
}
