import SwiftUI

struct EventContextPreview: View {
    let context: EventContext
    private var event: Event { context.event }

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
            time: "\(event.shortWeekDay( locale: locale)) " + event.timeAsString,
            stageName: event.stage.localizedName(locale: locale),
            tag: event.tag?.localizedName(locale: locale).uppercased(), note: nonBlank(context.artistNote),
            summary: context.isArtistSummaryEnabled ? nonBlank(event.artist.summary(locale: locale)) : nil,
            rating: rating, isSaved: context.isSaved,
            tintColor: Color.okhsl(
                h: event.artist.artistType.okhslHue, s: colorScheme == .dark ? 0.68 : 0.74,
                l: colorScheme == .dark ? 0.68 : 0.62))
    }

    private var friendBadges: FriendSavedEventBadges? {
        guard !context.friendProfilesWhoSavedEvent.isEmpty else { return nil }
        return FriendSavedEventBadges(
            eventID: event.id, profiles: context.friendProfilesWhoSavedEvent, style: .plainInline)
    }

    private var rating: EventContextPreviewData.Rating? {
        switch context.artistRating {
        case ..<0: return .negative(iconName: context.artistIconName ?? "hand.thumbsdown.fill")
        case 0: return nil
        default:
            return .positive(value: context.artistRating, iconName: context.artistIconName ?? context.likeIconName)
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
    @MainActor static var previews: some View {
        EventContextPreview(
            context: EventContext(
                event: .example, destination: .artist(for: .example),
                isSaved: true, artistRating: 2, artistIconName: nil, friendProfilesWhoSavedEvent: [],
                artistNote: "Meet at the left side of the stage.", isArtistSummaryEnabled: true)
        )
        .previewMockEnvironment(suiteName: "EventContextPreviewShowcase").previewLayout(.sizeThatFits)
    }
}
