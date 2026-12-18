import SwiftUI

struct ScheduleEventCell: View {
    let context: EventContext

    var body: some View {
        let event = context.event
        NavigationLink(value: context.destination) {
            ScheduleEventRowContent(
                time: event.timeAsString, title: event.artist.formattedName, stage: event.stage.localizedName,
                tag: event.tag?.localizedName
            ) {
                ArtistListRowImage(artist: event.artist)
            } accessories: {
                EventAccessories(context: context)
            }
            .eventContextMenu(context)
        }
    }
}

struct ScheduleEventCell_Previews: PreviewProvider {
    static var previews: some View {
        ScheduleEventCell(
            context: EventContext(
                event: .example, destination: .artist(for: .example),
                isSaved: false, artistRating: 0, artistIconName: nil, friendProfilesWhoSavedEvent: [],
                artistNote: nil, isArtistSummaryEnabled: true))
    }
}
