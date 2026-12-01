import SwiftUI

struct EventContextPreviewState {
    let isSaved: Bool
    let artistRating: Int
    let artistIconName: String?
    let friendProfilesWhoSavedEvent: [SharedFestivalProfile]
    let artistNote: String?
    let isArtistSummaryEnabled: Bool
    let likeIconName: String

    @MainActor
    init(
        event: Event,
        profile: FestivalProfileStore,
        friends: FriendProfilesStore,
        settings: UserSettings
    ) {
        isSaved = profile.isEventSaved(event.id)
        artistRating = profile.rating(for: event.artist.id)
        artistIconName = profile.iconName(forArtistID: event.artist.id)
        friendProfilesWhoSavedEvent = friends.friendProfilesSavingEvent(event.id)
        artistNote = profile.noteText(for: event.artist)
        isArtistSummaryEnabled = settings.aiSummaryEnabled
        likeIconName = settings.likeIcon
    }

    init(
        isSaved: Bool,
        artistRating: Int,
        artistIconName: String?,
        friendProfilesWhoSavedEvent: [SharedFestivalProfile],
        artistNote: String?,
        isArtistSummaryEnabled: Bool,
        likeIconName: String = "heart.fill"
    ) {
        self.isSaved = isSaved
        self.artistRating = artistRating
        self.artistIconName = artistIconName
        self.friendProfilesWhoSavedEvent = friendProfilesWhoSavedEvent
        self.artistNote = artistNote
        self.isArtistSummaryEnabled = isArtistSummaryEnabled
        self.likeIconName = likeIconName
    }
}

struct EventContextPreview: View {
    let event: Event
    let state: EventContextPreviewState

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    var body: some View {
        EventContextPreviewContent(data: displayData, friendBadges: friendBadges) {
            ArtistImageView(artist: event.artist, fullImage: true, loadingStyle: .quiet)
        }
    }

    private var displayData: EventContextPreviewData {
        EventContextPreviewData(
            artistName: event.artist.formattedName,
            time: "\(event.shortWeekDay(calendar: .current, locale: locale)) " + event.timeAsString,
            stageName: event.stage.localizedName(locale: locale),
            tag: event.tag?.localizedName(locale: locale).uppercased(),
            note: nonBlank(state.artistNote),
            summary: state.isArtistSummaryEnabled ? nonBlank(event.artist.summary(locale: locale)) : nil,
            rating: rating,
            isSaved: state.isSaved,
            tintColor: Color.okhsl(
                h: event.artist.artistType.okhslHue,
                s: colorScheme == .dark ? 0.68 : 0.74,
                l: colorScheme == .dark ? 0.68 : 0.62
            )
        )
    }

    private var friendBadges: FriendSavedEventBadges? {
        guard !state.friendProfilesWhoSavedEvent.isEmpty else { return nil }
        return FriendSavedEventBadges(
            eventID: event.id, profiles: state.friendProfilesWhoSavedEvent, style: .plainInline
        )
    }

    private var rating: EventContextPreviewData.Rating? {
        switch state.artistRating {
        case ..<0:
            return .negative(iconName: state.artistIconName ?? "hand.thumbsdown.fill")
        case 0:
            return nil
        default:
            return .positive(value: state.artistRating, iconName: state.artistIconName ?? state.likeIconName)
        }
    }

    private func nonBlank(_ text: String?) -> String? {
        guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        return value
    }
}

struct EventContextPreview_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        EventContextPreview(
            event: .example,
            state: EventContextPreviewState(
                isSaved: true,
                artistRating: 2,
                artistIconName: nil,
                friendProfilesWhoSavedEvent: [],
                artistNote: "Meet at the left side of the stage.",
                isArtistSummaryEnabled: true
            )
        )
            .previewMockEnvironment(suiteName: "EventContextPreviewShowcase")
            .previewLayout(.sizeThatFits)
    }
}
