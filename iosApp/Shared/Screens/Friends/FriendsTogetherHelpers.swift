#if os(iOS)
    import Foundation
    import RudolstadtCore

    func sortedFriendProfiles(_ profiles: [SharedFestivalProfile]) -> [SharedFestivalProfile] {
        profiles.sorted { lhs, rhs in
            lhs.badge.displayName.localizedCaseInsensitiveCompare(rhs.badge.displayName)
                == .orderedAscending
        }
    }

    func friendProfilesSavingEvent(
        _ event: Event,
        from profiles: [SharedFestivalProfile]
    ) -> [SharedFestivalProfile] {
        profiles.filter { friendProfile in
            friendProfile.saved.contains { $0.intValue == event.id }
        }
    }

    struct FriendRecommendationContext {
        private let discovery: FriendDiscovery
        private let byArtist: [Int: Artist]
        private let byEvent: [Int: Event]

        init(artists: [Artist], events: [Event]) {
            discovery = FriendDiscovery(artists: artists, events: events) { $0.formattedName }
            byArtist = Dictionary(
                artists.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            byEvent = Dictionary(
                events.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        }

        func recommendations(
            friendProfiles: [SharedFestivalProfile], savedEventIDs: [Int], ratings: [String: Int]
        ) -> [FriendArtistRecommendation] {
            let values = Dictionary(
                ratings.compactMap { key, value in Int(key).map { ($0, value) } },
                uniquingKeysWith: { _, last in last })
            let recommendations = discovery.recommendations(
                profiles: friendProfiles.map(FriendProfile.init),
                savedEventIDs: Set(KotlinCore.ids(savedEventIDs)), ratings: KotlinCore.ratings(values),
                collation: KotlinCore.localizedCollation)
            let byProfile = Dictionary(
                friendProfiles.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            return recommendations.compactMap { recommendation in
                guard let artist = byArtist[Int(recommendation.artistID)] else { return nil }
                let contributions = recommendation.contributions.compactMap {
                    value -> FriendArtistRecommendation.Contribution? in
                    guard let profile = byProfile[value.profileID] else { return nil }
                    let kind: FriendArtistRecommendation.Contribution.Kind
                    if let id = value.eventID, let event = byEvent[id.intValue] {
                        kind = .savedEvent(event)
                    } else if let preference = profile.preferences.last(where: {
                        $0.artistID == value.artistID
                    }) {
                        kind = .rating(preference.native)
                    } else {
                        return nil
                    }
                    return FriendArtistRecommendation.Contribution(
                        profileID: profile.id, badge: profile.badge, kind: kind,
                        score: Int(value.score)
                    )
                }
                return FriendArtistRecommendation(
                    artist: artist, contributions: contributions, score: Int(recommendation.score))
            }
        }
    }

    struct FriendArtistRecommendation: Identifiable {
        struct Contribution: Identifiable {
            enum Kind {
                case savedEvent(Event)
                case rating(FestivalArtistPreference)
            }

            let profileID: String
            let badge: FestivalProfileBadge
            let kind: Kind
            let score: Int

            var id: String {
                switch kind {
                case .savedEvent(let event):
                    return "\(profileID)-saved-\(event.id)"
                case .rating(let preference):
                    return "\(profileID)-rating-\(preference.artistID)"
                }
            }
        }

        let artist: Artist
        let contributions: [Contribution]
        let score: Int

        var id: Int {
            artist.id
        }

        var highlightedEventID: Int? {
            contributions.compactMap { contribution in
                if case .savedEvent(let event) = contribution.kind {
                    return event.id
                }
                return nil
            }
            .first
        }
    }
#endif
