import SwiftUI

struct StageEventCell: View {
    let event: Event
    let contextPreviewState: EventContextPreviewState
    let onToggleSaved: () -> Void

    var body: some View {
        StageEventRowContent(artistName: event.artist.formattedName, time: event.timeAsString,
                             tag: event.tag?.localizedName.uppercased()) {
            ArtistListRowImage(artist: event.artist)
        } accessories: {
            EventAccessories(event: event, state: contextPreviewState, style: .compact, onToggleSaved: onToggleSaved)
        }
        .eventContextMenu(event: event, state: contextPreviewState, onToggleSaved: onToggleSaved)
        .accessibilityIdentifier("event-\(event.id)")
    }

}

struct StageEventCell_Previews: PreviewProvider {
    static var previews: some View {
        StageEventCell(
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
            .padding()
            .background(Color(.systemGroupedBackground))
    }
}
