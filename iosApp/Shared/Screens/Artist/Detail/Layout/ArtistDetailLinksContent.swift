import SwiftUI

enum ArtistDetailLinkLayout {
    static let buttonSize: CGFloat = 50
    static let iconSize: CGFloat = 24
    static let spacing: CGFloat = 8
}

struct ArtistDetailLinkButton: View, Identifiable {
    let id: String
    let label: Text
    let icon: Image
    var scale: CGFloat = 1
    let action: () -> Void

    @Environment(\.festivalAccentColor) private var accentColor
    @Environment(\.artistDetailTheme) private var theme

    var body: some View {
        let size = ArtistDetailLinkLayout.buttonSize
        let iconSize = ArtistDetailLinkLayout.iconSize
        let button = Button(action: action) {
            icon.renderingMode(.template).resizable().scaledToFit()
                .frame(width: iconSize, height: iconSize).scaleEffect(scale)
                .frame(width: size, height: size).contentShape(Circle())
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .accessibilityLabel(label).frame(width: size, height: size)

        Group {
            if #available(iOS 17.0, macOS 14.0, *) {
                button.buttonBorderShape(.circle)
            } else {
                button
            }
        }
        .background(theme.actionSurface, in: Circle()).foregroundStyle(accentColor)
    }
}

struct ArtistDetailLinksPanel<Preview: View>: View {
    let hasLinks: Bool
    let showsPreview: Bool
    let appleMusic: ArtistDetailLinkButton?
    let links: [ArtistDetailLinkButton]
    let attribution: Text
    let topPadding: CGFloat
    @ViewBuilder let preview: () -> Preview

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private var hasMusicButtons: Bool { showsPreview || appleMusic != nil }

    private var musicButtons: some View {
        HStack(spacing: ArtistDetailLinkLayout.spacing) {
            if showsPreview { preview().fixedSize(horizontal: true, vertical: false) }
            appleMusic
        }
    }

    private var linkButtons: some View { ForEach(links) { $0 } }

    private var stackedButtons: some View {
        VStack(alignment: .leading, spacing: ArtistDetailLinkLayout.spacing) {
            if hasMusicButtons { musicButtons }
            LazyVGrid(
                columns: [
                    GridItem(
                        .adaptive(
                            minimum: ArtistDetailLinkLayout.buttonSize,
                            maximum: ArtistDetailLinkLayout.buttonSize),
                        spacing: ArtistDetailLinkLayout.spacing)
                ], alignment: .leading, spacing: ArtistDetailLinkLayout.spacing
            ) { linkButtons }
        }
    }

    @ViewBuilder private var actionButtons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedButtons
        } else if #available(iOS 16.0, macOS 13.0, *) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: ArtistDetailLinkLayout.spacing) {
                    if hasMusicButtons { musicButtons }
                    linkButtons
                }
                stackedButtons
            }
        } else {
            stackedButtons
        }
    }

    var body: some View {
        if hasLinks {
            VStack(alignment: .leading, spacing: 5) {
                actionButtons
                if showsPreview { attribution.font(.caption2).foregroundStyle(.tertiary) }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 2).padding(.top, topPadding)
        }
    }
}
