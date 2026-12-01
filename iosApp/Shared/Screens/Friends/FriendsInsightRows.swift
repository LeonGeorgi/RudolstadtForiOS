#if os(iOS)
import SwiftUI

struct FriendsSeeAllRow: View {
    var body: some View {
        Label("friends.together.see_all", systemImage: "list.bullet")
    }
}

struct FriendEventSuggestionRow: View {
    let event: Event
    let profiles: [SharedFestivalProfile]

    var body: some View {
        FestivalListRow {
            EventTimeBadge(event: event)
        } content: {
            FestivalListRowTitle(event.artist.formattedName)

            Text(event.shortInformation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        } accessories: {
            FriendSavedEventBadges(
                eventID: event.id,
                profiles: profiles,
                style: .plainInline
            )
        }
    }
}

struct FriendArtistRecommendationCard: View {
    let recommendation: FriendArtistRecommendation
    var imageTransition: ArtistImageTransition? = nil

    var body: some View {
        RecommendationCard(title: recommendation.artist.formattedName) {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        } activity: {
            FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
        }
        .artistImageTransitionSource(imageTransition)
    }
}

struct FriendArtistRecommendationTile: View {
    let recommendation: FriendArtistRecommendation
    var imageTransition: ArtistImageTransition? = nil

    var body: some View {
        RecommendationTile(title: recommendation.artist.formattedName) {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        } activity: {
            FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
        }
        .artistImageTransitionSource(imageTransition)
    }
}

private struct FriendArtistRecommendationActivityRow: View {
    let contributions: [FriendArtistRecommendation.Contribution]
    @EnvironmentObject private var settings: UserSettings

    var body: some View {
        AdaptiveProfileActivityRow(
            contributions: contributions.map { contribution in
                let activity: ProfileActivityBadge.Activity
                switch contribution.kind {
                case .savedEvent: activity = .savedEvent
                case .rating(let preference):
                    activity = preference.badgeActivity(fallbackPositiveIcon: settings.likeIcon)
                }
                return ProfileActivityEntry(id: contribution.id, badge: contribution.badge.displayData,
                                            activity: activity)
            },
            backgroundColor: Color(.systemBackground),
            accessibilityText: contributions.map(\.reasonText).joined(separator: ", "))
    }
}

private extension FriendArtistRecommendation.Contribution {
    var reasonText: String {
        switch kind {
        case .savedEvent(let event):
            return String(
                format: friendsLocalizedString("friends.recommendations.reason.saved_event"),
                badge.displayName,
                FestivalDateUtilities.fullWeekDay(day: event.festivalDay),
                event.timeAsString,
                event.stage.localizedName
            )
        case .rating(let preference):
            let key = preference.rating == 1
                ? "friends.recommendations.reason.rating.one"
                : "friends.recommendations.reason.rating.other"
            return String(
                format: friendsLocalizedString(key),
                badge.displayName,
                Int64(preference.rating)
            )
        }
    }
}

struct FriendProfileListRow: View {
    let profile: SharedFestivalProfile
    let subtitle: String

    var body: some View {
        ProfileListRowContent(badge: profile.badge.displayData, subtitle: subtitle)
    }
}

#if DEBUG
struct FriendEventSuggestionRow_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        let environment = PreviewMockData.makeEnvironment(
            suiteName: "FriendEventSuggestionRowPreview"
        )
        let event = previewEvent(from: environment)

        List {
            FriendEventSuggestionRow(
                event: event,
                profiles: friendProfilesSavingEvent(
                    event,
                    from: environment.profile.friendProfilesStore.state.profiles
                )
            )
        }
        .previewEnvironment(environment)
        .previewLayout(.sizeThatFits)
    }

    private static func previewEvent(from environment: PreviewAppEnvironment) -> Event {
        let friendSavedEventIDs = Set(
            environment.profile.friendProfilesStore.state.profiles.flatMap { $0.saved.map(\.intValue) }
        )
        return environment.festivalData.events.first { event in
            friendSavedEventIDs.contains(event.id)
        } ?? environment.festivalData.events.first ?? .example
    }
}
#endif
#endif
