import SwiftUI

struct EventAccessories: View {
    let context: EventContext
    private var event: Event { context.event }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isPresentedInMapSheet) private var isPresentedInMapSheet

    var body: some View {
        let usesLargeControls = dynamicTypeSize.isAccessibilitySize
        HStack(spacing: usesLargeControls ? 8 : 6) {
            if context.artistRating != 0 {
                CompactArtistRatingSymbol(rating: context.artistRating, iconName: context.artistIconName)
                    .scaleEffect(usesLargeControls ? 1.3 : 1)
                    .frame(width: usesLargeControls ? 30 : nil, height: usesLargeControls ? 30 : nil)
            }

            if !context.friendProfilesWhoSavedEvent.isEmpty {
                let badges = FriendSavedEventBadges(
                    eventID: event.id, profiles: context.friendProfilesWhoSavedEvent, style: .plainInline
                )
                .frame(minWidth: 24, minHeight: 24, alignment: .center)

                if usesLargeControls { badges.scaleEffect(1.25).frame(width: 38, height: 30) } else { badges }
            }

            if usesLargeControls {
                EventSavedIcon(event: event, isSaved: context.isSaved).font(.system(size: 24))
            } else {
                EventSavedIcon(
                    event: event, isSaved: context.isSaved,
                    symbolAlignment: isPresentedInMapSheet ? .center : .trailing)
            }
        }
    }
}
