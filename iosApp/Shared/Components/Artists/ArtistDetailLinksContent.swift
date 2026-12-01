import SwiftUI

enum ArtistDetailLinkLayout {
    static let buttonSize: CGFloat = 50
    static let iconSize: CGFloat = 24
    static let spacing: CGFloat = 8
}

struct ArtistDetailLinksContent<Music: View, Links: View>: View {
    let hasLinks: Bool
    let hasMusicButtons: Bool
    let showsAttribution: Bool
    let attribution: Text
    let topPadding: CGFloat
    @ViewBuilder let music: () -> Music
    @ViewBuilder let links: () -> Links
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var linkButtonGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(
                    .adaptive(
                        minimum: ArtistDetailLinkLayout.buttonSize,
                        maximum: ArtistDetailLinkLayout.buttonSize
                    ),
                    spacing: ArtistDetailLinkLayout.spacing
                )
            ],
            alignment: .leading,
            spacing: ArtistDetailLinkLayout.spacing
        ) {
            links()
        }
    }

    @ViewBuilder
    private var artistActionsView: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: ArtistDetailLinkLayout.spacing) {
                if hasMusicButtons {
                    music()
                }
                linkButtonGrid
            }
        } else if #available(iOS 16.0, macOS 13.0, *) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: ArtistDetailLinkLayout.spacing) {
                    if hasMusicButtons {
                        music()
                    }
                    links()
                }

                VStack(
                    alignment: .leading,
                    spacing: ArtistDetailLinkLayout.spacing
                ) {
                    if hasMusicButtons {
                        music()
                    }
                    linkButtonGrid
                }
            }
        } else {
            VStack(alignment: .leading, spacing: ArtistDetailLinkLayout.spacing) {
                if hasMusicButtons { music() }
                linkButtonGrid
            }
        }
    }

    var body: some View {
        Group {
            if hasLinks {
                VStack(alignment: .leading, spacing: 5) {
                    artistActionsView

                    if showsAttribution {
                        attribution
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
                .padding(.top, topPadding)
            }
        }
    }
}

struct ArtistDetailLinkIcon: View {
    let icon: Image
    let scale: CGFloat

    var body: some View {
        icon
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(
                width: ArtistDetailLinkLayout.iconSize,
                height: ArtistDetailLinkLayout.iconSize
            )
            .scaleEffect(scale)
            .frame(
                width: ArtistDetailLinkLayout.buttonSize,
                height: ArtistDetailLinkLayout.buttonSize
            )
            .contentShape(Circle())
    }
}

/// Complete app control, including its theme and platform button treatment.
struct ArtistDetailLinkButton: View {
    let label: Text
    let icon: Image
    var scale: CGFloat = 1
    let action: () -> Void

    @Environment(\.festivalAccentColor) private var accentColor
    @Environment(\.artistDetailTheme) private var theme

    var body: some View {
        Button(action: action) {
            ArtistDetailLinkIcon(icon: icon, scale: scale)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .accessibilityLabel(label)
        .modifier(ArtistDetailLinkButtonStyle(backgroundColor: theme.actionSurface, foregroundColor: accentColor))
    }
}

private struct ArtistDetailLinkButtonStyle: ViewModifier {
    let backgroundColor: Color
    let foregroundColor: Color

    func body(content: Content) -> some View {
        shaped(content.frame(width: ArtistDetailLinkLayout.buttonSize, height: ArtistDetailLinkLayout.buttonSize))
            .background(backgroundColor, in: Circle())
            .foregroundStyle(foregroundColor)
    }

    @ViewBuilder
    private func shaped<Label: View>(_ label: Label) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) { label.buttonBorderShape(.circle) }
        else { label }
    }

}

struct ArtistDetailLinkData: Identifiable {
    let id: String
    let label: Text
    let icon: Image
    var scale: CGFloat = 1
}

/// Shared ordering and controls; the adapter resolves destinations and owns playback.
struct ArtistDetailLinksPanel<Preview: View>: View {
    let hasLinks: Bool
    let showsPreview: Bool
    let appleMusic: ArtistDetailLinkData?
    let links: [ArtistDetailLinkData]
    let attribution: Text
    let topPadding: CGFloat
    @ViewBuilder let preview: () -> Preview
    let onOpenLink: (String) -> Void

    var body: some View {
        ArtistDetailLinksContent(hasLinks: hasLinks, hasMusicButtons: showsPreview || appleMusic != nil,
            showsAttribution: showsPreview, attribution: attribution, topPadding: topPadding) {
            HStack(spacing: ArtistDetailLinkLayout.spacing) {
                if showsPreview { preview().fixedSize(horizontal: true, vertical: false) }
                if let appleMusic { button(appleMusic) }
            }
        } links: {
            ForEach(links) { button($0) }
        }
    }

    private func button(_ link: ArtistDetailLinkData) -> some View {
        ArtistDetailLinkButton(label: link.label, icon: link.icon, scale: link.scale) { onOpenLink(link.id) }
    }
}
