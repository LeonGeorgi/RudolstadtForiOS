import SwiftUI

struct ScheduleEventCell: View {
    let event: Event
    let contextPreviewState: EventContextPreviewState
    let onToggleSaved: () -> Void

    var body: some View {
        ScheduleEventRowContent(
            time: event.timeAsString, title: event.artist.formattedName,
            stage: event.stage.localizedName, tag: event.tag?.localizedName
        ) {
            ArtistListRowImage(artist: event.artist)
        } accessories: {
            EventAccessories(
                event: event, state: contextPreviewState, style: .compact,
                onToggleSaved: onToggleSaved)
        }
        .eventContextMenu(event: event, state: contextPreviewState, onToggleSaved: onToggleSaved)
    }
}

struct ScheduleEventCell_Previews: PreviewProvider {
    static var previews: some View {
        ScheduleEventCell(
            event: .example,
            contextPreviewState: EventContextPreviewState(
                isSaved: false,
                artistRating: 0,
                artistIconName: nil,
                friendProfilesWhoSavedEvent: [],
                artistNote: nil,
                isArtistSummaryEnabled: true
            ),
            onToggleSaved: {}
        )
    }
}
