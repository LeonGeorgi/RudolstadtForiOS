import SwiftUI

struct EventAccessories: View {
    let event: Event
    let state: EventContextPreviewState

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isPresentedInMapSheet) private var isPresentedInMapSheet

    var body: some View {
        let usesLargeControls = dynamicTypeSize.isAccessibilitySize
        HStack(spacing: usesLargeControls ? 8 : 6) {
            if state.artistRating != 0 {
                CompactArtistRatingSymbol(rating: state.artistRating, iconName: state.artistIconName)
                    .scaleEffect(usesLargeControls ? 1.3 : 1)
                    .frame(
                        width: usesLargeControls ? 30 : nil,
                        height: usesLargeControls ? 30 : nil)
            }

            if !state.friendProfilesWhoSavedEvent.isEmpty {
                let badges = FriendSavedEventBadges(
                    eventID: event.id, profiles: state.friendProfilesWhoSavedEvent, style: .plainInline
                )
                .frame(minWidth: 24, minHeight: 24, alignment: .center)

                if usesLargeControls {
                    badges.scaleEffect(1.25).frame(width: 38, height: 30)
                } else {
                    badges
                }
            }

            if usesLargeControls {
                EventSavedIcon(event: event, isSaved: state.isSaved)
                    .font(.system(size: 24))
            } else {
                EventSavedIcon(
                    event: event, isSaved: state.isSaved,
                    symbolAlignment: isPresentedInMapSheet ? .center : .trailing)
            }
        }
    }
}
