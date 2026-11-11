#if os(iOS)
import SwiftUI

struct FriendSectionLinkLabel: View {
    let title: Text

    var body: some View {
        HStack(spacing: 7) {
            title
                .font(.title2.bold())
                .foregroundStyle(.primary)
            Image(systemName: "chevron.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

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

    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 16

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.aspectRatio(1, contentMode: .fit)

            VStack(alignment: .leading, spacing: 8) {
                Text(recommendation.artist.formattedName)
                    .font(.system(size: titleSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .background {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .artistImageTransitionSource(imageTransition)
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.24 : 0.08),
                radius: 10, x: 0, y: 3)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct FriendArtistRecommendationTile: View {
    let recommendation: FriendArtistRecommendation
    var imageTransition: ArtistImageTransition? = nil

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var titleLineHeight: CGFloat = 20

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.aspectRatio(1, contentMode: .fit)

            VStack(alignment: .leading, spacing: 2) {
                Text(recommendation.artist.formattedName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .frame(maxWidth: .infinity, minHeight: titleLineHeight, alignment: .leading)

                FriendArtistRecommendationActivityRow(contributions: recommendation.contributions)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
        }
        .background {
            FriendRecommendationArtwork(artist: recommendation.artist)
                .id(recommendation.artist.fullImageUrl ?? recommendation.artist.thumbImageUrl)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .artistImageTransitionSource(imageTransition)
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.28 : 0.10),
                radius: 18, x: 0, y: 6)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct FriendArtistRecommendationActivityRow: View {
    let contributions: [FriendArtistRecommendation.Contribution]

    private let badgeDiameter: CGFloat = 24
    private let badgeSpacing: CGFloat = -2

    var body: some View {
        if let first = contributions.first {
            let reasons = contributions.map(\.reasonText)
            let otherActivityIndex = contributions.firstIndex { $0.isSavedEvent != first.isSavedEvent }
            // Reserve a single line, including the counter at larger Dynamic Type sizes.
            counter(1)
                .hidden()
                .frame(maxWidth: .infinity, minHeight: badgeDiameter)
                .overlay {
                    GeometryReader { geometry in
                        let capacity = Int(
                            (geometry.size.width + badgeSpacing) / (badgeDiameter + badgeSpacing)
                        )
                        let maximum = min(contributions.count, max(0, capacity))
                        ViewThatFits(in: .horizontal) {
                            ForEach((0...maximum).reversed(), id: \.self) { count in
                                badgeRow(visibleCount: count, otherActivityIndex: otherActivityIndex)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }
                }
                .padding([.bottom, .trailing], 2)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(reasons.joined(separator: ", ")))
        }
    }

    private func badgeRow(visibleCount: Int, otherActivityIndex: Int?) -> some View {
        var visible = Array(contributions.prefix(visibleCount))
        // Keep one of each activity visible when the row has room for both.
        if visibleCount > 1, let otherActivityIndex, otherActivityIndex >= visibleCount {
            visible[visibleCount - 1] = contributions[otherActivityIndex]
        }

        return HStack(spacing: 6) {
            if !visible.isEmpty {
                HStack(spacing: badgeSpacing) {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { index, contribution in
                        FriendActivityBadge(
                            badge: contribution.badge,
                            activity: contribution.activity,
                            style: .detailInline,
                            diameter: badgeDiameter
                        )
                        .zIndex(-Double(index))
                    }
                }
            }

            if visibleCount < contributions.count {
                counter(contributions.count - visibleCount)
            }
        }
    }

    private func counter(_ count: Int) -> some View {
        Text("+\(count)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white.opacity(0.9))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}

private extension FriendArtistRecommendation.Contribution {
    var isSavedEvent: Bool {
        if case .savedEvent = kind { return true }
        return false
    }

    var activity: FriendActivityBadge.Activity {
        switch kind {
        case .savedEvent: .savedEvent
        case .rating(let preference): .rating(preference)
        }
    }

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
        HStack(spacing: 14) {
            FestivalProfileBadgeAvatar(
                badge: profile.badge,
                diameter: 42
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(profile.badge.displayName)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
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
