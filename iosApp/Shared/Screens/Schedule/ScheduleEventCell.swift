import SwiftUI

extension ConcertRow where Artwork == ArtistListRowImage, Accessories == EventAccessories {
    init(context: EventContext, showsStage: Bool) {
        let event = context.event
        self.init(
            time: event.timeAsString, title: event.artist.formattedName,
            stage: showsStage ? event.stage.localizedName : nil, tag: event.tag?.localizedName
        ) {
            ArtistListRowImage(artist: event.artist)
        } accessories: {
            EventAccessories(context: context)
        }
    }
}

struct ScheduleEventCell: View {
    let context: EventContext

    var body: some View {
        NavigationLink(value: context.destination) {
            ConcertRow(context: context, showsStage: true).eventContextMenu(context)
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
