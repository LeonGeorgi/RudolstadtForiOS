import SwiftUI

private enum ArtistRatingOptions {
    static let defaultAlternativeIcon = "hand.thumbsdown.fill"

    static let alternativeIcons = [
        "hand.thumbsdown.fill",
        "questionmark.circle.fill",
        "exclamationmark.triangle.fill",
        "clock.arrow.trianglehead.counterclockwise.rotate.90",
        "zzz",
        "moon.zzz.fill",
    ]

    static func localizedPositiveLabel(
        for rating: Int,
        iconName: String
    ) -> String {
        let iconKey = iconName == "flame.fill" ? ".flame" : ""
        return NSLocalizedString(
            "artist.rating.set\(iconKey).\(rating)",
            comment: "Artist rating option"
        )
    }

    static func localizedAlternativeLabel(for icon: String) -> String {
        let key = "artist.icon.\(icon)"
        let localizedLabel = NSLocalizedString(key, comment: "Icon for artist")
        guard localizedLabel != key else {
            return NSLocalizedString(
                "artist.icon.other",
                comment: "Generic alternative artist rating"
            )
        }
        return localizedLabel
    }

    static func localizedCurrentValue(
        for rating: Int,
        iconName: String
    ) -> String {
        if rating < 0 {
            return NSLocalizedString(
                "artist.rating.current.other",
                comment: "Current alternative artist rating"
            )
        }

        let iconKey = rating > 0 && iconName == "flame.fill" ? ".flame" : ""
        return NSLocalizedString(
            "artist.rating.current\(iconKey).\(rating)",
            comment: "Current artist rating"
        )
    }
}

struct ArtistRatingPopoverButton: View {
    private enum Layout {
        static let buttonSize: CGFloat = 50
        static let iconSize: CGFloat = 24
        static let iconSpread: CGFloat = 6
        static let friendRatingsVerticalOffset: CGFloat = -30
    }

    let artist: Artist
    var reservesSpaceForFriendRatings = false

    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject private var profile: FestivalProfileStore
    @EnvironmentObject private var friends: FriendProfilesStore
    @State private var isShowingRatingPalette = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(iOS)
    @State private var ratingSelectionFeedback = false
    #endif

    private var rating: Int {
        profile.rating(for: artist.id)
    }

    private var artistIcon: String? {
        guard rating < 0 else {
            return nil
        }

        return profile.iconName(forArtistID: artist.id)
            ?? ArtistRatingOptions.defaultAlternativeIcon
    }

    private var friendRatingSummary: FriendArtistRatingSummary? {
        friends.friendArtistRatingSummary(for: artist.id)
    }

    var body: some View {
        if profile.userDataPolicy.artistRatings != .editable {
            if rating != 0 {
                triggerLabel
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("artist.rating.menu"))
                    .accessibilityValue(Text(triggerAccessibilityValue))
            }
        } else {
            #if os(iOS)
            VStack(alignment: .trailing, spacing: 12) {
                if let friendRatingSummary {
                    FriendArtistRatingsButton(summary: friendRatingSummary)
                }
                ratingButton
            }
            #else
            ratingButton
            .overlay(alignment: .topTrailing) {
                if let friendRatingSummary {
                    FriendArtistRatingsBubble(
                        summary: friendRatingSummary,
                        style: .detailInline
                    )
                    .fixedSize()
                    .offset(y: Layout.friendRatingsVerticalOffset)
                }
            }
            .padding(
                .top,
                reservesSpaceForFriendRatings && friendRatingSummary != nil
                    ? -Layout.friendRatingsVerticalOffset
                    : 0
            )
            #endif
        }
    }

    @ViewBuilder private var ratingButton: some View {
        let button = Button {
            isShowingRatingPalette = true
        } label: {
            triggerLabel
                .accessibilityElement(children: .ignore)
        }
        .buttonStyle(.plain)
        .buttonBorderShape(.circle)
        .disabled(!artist.isMetadataAvailable)
        .accessibilityLabel(Text("artist.rating.menu"))
        .accessibilityValue(Text(triggerAccessibilityValue))
        #if os(iOS)
        .sensoryFeedback(.selection, trigger: ratingSelectionFeedback)
        #endif

        #if os(iOS)
        if dynamicTypeSize.isAccessibilitySize {
            button.sheet(isPresented: $isShowingRatingPalette) {
                NavigationStack {
                    ScrollView { palette }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("common.close", systemImage: "xmark") { isShowingRatingPalette = false }
                            }
                        }
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        } else {
            button.popover(isPresented: $isShowingRatingPalette) {
                palette.presentationCompactAdaptation(.popover)
            }
        }
        #else
        button.popover(isPresented: $isShowingRatingPalette) { palette }
        #endif
    }

    private var palette: some View {
        ArtistRatingPalette(artist: artist) {
            #if os(iOS)
            ratingSelectionFeedback.toggle()
            #endif
        }
    }

    private var triggerLabel: some View {
        RatingTriggerControlLabel(rating: rating, positiveIcon: settings.likeIcon, alternativeIcon: artistIcon,
            buttonSize: Layout.buttonSize, iconSize: Layout.iconSize, iconSpread: Layout.iconSpread)
    }

    private var triggerAccessibilityValue: String {
        guard let artistIcon else {
            return ArtistRatingOptions.localizedCurrentValue(
                for: rating,
                iconName: settings.likeIcon
            )
        }

        return String.localizedStringWithFormat(
            NSLocalizedString(
                "artist.rating.icon_picker.selected",
                comment: "Selected alternative artist rating"
            ),
            ArtistRatingOptions.localizedAlternativeLabel(for: artistIcon)
        )
    }
}

private struct ArtistRatingPalette: View {
    let artist: Artist
    let onSelectionChanged: () -> Void
    @Environment(\.festivalAccentColor) private var accent
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject private var profile: FestivalProfileStore

    private var rating: Int { profile.rating(for: artist.id) }
    private var selectedIcon: String? {
        rating < 0 ? profile.iconName(forArtistID: artist.id) ?? ArtistRatingOptions.defaultAlternativeIcon : nil
    }

    var body: some View {
        RatingPaletteContent(
            rating: rating, selectedIcon: selectedIcon, positiveIcon: settings.likeIcon, accentColor: accent,
            title: String(localized: "artist.rating.menu"), resetLabel: String(localized: "artist.rating.reset"),
            markersTitle: String(localized: "artist.rating.icon_picker"),
            alternativeOptions: ArtistRatingOptions.alternativeIcons.map {
                RatingMarkerOption(iconName: $0, label: ArtistRatingOptions.localizedAlternativeLabel(for: $0))
            },
            positiveLabel: { ArtistRatingOptions.localizedPositiveLabel(for: $0, iconName: settings.likeIcon) },
            currentValueLabel: ArtistRatingOptions.localizedCurrentValue(for: rating, iconName: settings.likeIcon),
            compact: verticalSizeClass == .compact,
            reset: {
                profile.setArtistRating(for: artist, rating: 0)
                dismiss()
            },
            setRating: { selectedRating in
                let didChange = rating != selectedRating
                profile.setArtistRating(for: artist, rating: selectedRating)
                if didChange { onSelectionChanged() }
                dismiss()
            },
            setMarker: { icon in
                let didChange = selectedIcon != icon
                profile.setArtistIcon(for: artist, icon: icon)
                if didChange { onSelectionChanged() }
                dismiss()
            })
    }
}

#Preview {
    ArtistRatingPopoverButton(
        artist: .example
    )
    .environmentObject(UserSettings())
    .environmentObject(FestivalProfileStore(cloudSyncEnabled: false))
}
