import SwiftUI

/// Prepared display inputs for the complete detail page. No festival models, stores or playback services.
@MainActor
enum ArtistDetailGallery {
    private struct Event: Identifiable {
        let id: Int
        let day: String
        let time: String
        let stage: String
        let isSaved: Bool
        let isHighlighted: Bool
    }

    private struct Fixture {
        let title: String
        let summary: String?
        let note: String?
        let description: String
        let countries: [LocalizedArtistCountry]
        let events: [Event]
        let showsLinks: Bool
        let showsSpotify: Bool
        let showsVideo: Bool
        let readOnly: Bool
        let similarArtists: [String]
    }

    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let variants: [(String, String, CGFloat, CGFloat, Bool, Bool, DynamicTypeSize)] = [
            ("portrait", "Portrait · edge-to-edge artwork", 390, 920, true, false, .large),
            ("compact", "Narrow · minimal information", 320, 850, false, false, .large),
            ("wide", "Wide · inset artwork", 820, 1080, false, false, .large),
            ("landscape", "Landscape · two columns", 844, 390, false, true, .large),
            ("landscape-short", "Landscape · limited height", 844, 210, false, true, .large),
            ("accessibility", "Accessibility layout", 390, 1180, true, false, .accessibility2),
            ("readonly", "Read-only profile with note", 390, 1080, true, false, .large),
            ("minimal", "No optional content", 390, 850, true, false, .large),
            ("complete", "Long page · all sections", 390, 1480, true, false, .large),
        ]
        return variants.map { name, title, width, height, hero, columns, typeSize in
            let fixture = fixture(minimal: name == "minimal" || name == "compact",
                                  readOnly: name == "readonly", longName: name == "accessibility",
                                  showsSpotify: name == "complete")
            let content = page(fixture, hero: hero, columns: columns, width: width, dark: dark)
                .frame(width: width, height: height)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, typeSize)
                .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "artist-detail-\(name)-\(mode)",
                title: "Artist details · \(title) · \(mode)", size: CGSize(width: width, height: height),
                content: AnyView(content), usesHostingView: true)
        }
    }

    private static func fixture(minimal: Bool, readOnly: Bool, longName: Bool, showsSpotify: Bool) -> Fixture {
        Fixture(title: longName ? "La Vespa Cougourdon Ourchestra mit besonderen Gästen" : "Marla Moya",
            summary: minimal ? nil : "Warmer Indie-Folk mit klarer Stimme, leisen Zwischentönen und viel Raum zum Zuhören.",
            note: minimal ? nil : "Früh da sein! Danach noch genug Zeit für den Weg zur nächsten Bühne lassen.",
            description: minimal ? "" : "Marla Moya verbindet Folk und Pop zu einer eigenen Klangwelt. Ihre Songs erzählen von Begegnungen, Aufbrüchen und dem Wunsch, unterwegs ein Stück Heimat zu finden.\n\nAuf der Bühne treffen ruhige Passagen auf kraftvolle Momente. Gemeinsam mit ihrer Band entsteht ein Konzert, das zum Zuhören und Mitgehen einlädt.",
            countries: minimal ? [] : [.init(countryCode: "DE", name: "Deutschland"), .init(countryCode: "FR", name: "Frankreich")],
            events: minimal ? [] : [
                Event(id: 1, day: "Fr", time: "18:30", stage: "Große Bühne Markt", isSaved: true, isHighlighted: true),
                Event(id: 2, day: "Sa", time: "20:00", stage: "Konzertbühne Heinepark", isSaved: false, isHighlighted: false),
            ],
            showsLinks: !minimal, showsSpotify: showsSpotify, showsVideo: !minimal, readOnly: readOnly,
            similarArtists: minimal ? [] : ["Duo Ruut", "Makatumbe"])
    }

    private static func page(_ data: Fixture, hero: Bool, columns: Bool, width: CGFloat, dark: Bool) -> some View {
        let theme = ArtistDetailTheme.fallback(for: dark ? .dark : .light)
        let margin: CGFloat = width > 700 && !columns ? 24 : 16
        return ArtistDetailLayout(
            title: data.title, summary: data.summary, note: data.note,
            countries: data.countries, description: data.description,
            usesEdgeToEdgeHero: hero, allowsColumns: columns, horizontalMargin: margin,
            onTitleVisibilityChange: { _ in }, onCountrySelected: { _ in }, onEditNote: data.readOnly ? nil : {}
        ) { presentation in
            artwork(presentation, columns: columns, theme: theme)
        } rating: { _ in
            rating(data)
        } program: { spacing in
            links(data, topPadding: spacing)
            if !data.events.isEmpty { events(data, margin: margin).padding(.top, spacing) }
            if data.showsVideo {
                ArtistDetailVideoSection(title: Text("VIDEO")) {
                    VideoPreviewFrame(backgroundColor: theme.contentSurface, borderColor: theme.imageBorder) {
                        VideoPreviewLabel(title: Text("Video laden")) { ArtistPlaceholderImage(fullImage: true) }
                    }
                }
                .padding(.top, spacing)
            }
        } related: { spacing in
            if !data.similarArtists.isEmpty {
                ArtistDetailSimilarSection(title: Text("Ähnliche Künstler")) {
                    ForEach(data.similarArtists, id: \.self) { name in
                        Button(action: {}) {
                            ArtistDetailSimilarLabel(
                                title: name, countries: "Deutschland",
                                artwork: ArtistPlaceholderImage().frame(width: 56, height: 49)
                                    .clipShape(RoundedRectangle(cornerRadius: 8)),
                                rating: EmptyView())
                        }
                    }
                }
                .padding(.top, spacing)
            }
        }
        .environment(\.artistDetailTheme, theme)
    }

    private static func artwork(_ presentation: ArtistDetailImagePresentation, columns: Bool,
                                theme: ArtistDetailTheme) -> some View {
        ArtistDetailArtwork(presentation: presentation, borderColor: theme.imageBorder, isCompactHeight: columns) { _ in
            ArtistPlaceholderImage(fullImage: true)
        }
    }

    private static func rating(_ data: Fixture) -> some View {
        RatingTriggerControlLabel(rating: data.events.isEmpty ? 0 : 3,
                                  positiveIcon: "heart.fill", alternativeIcon: nil)
    }

    private static func links(_ data: Fixture, topPadding: CGFloat) -> some View {
        let music = ArtistDetailLinkButton(id: "appleMusic", label: Text("Apple Music"), icon: Image(systemName: "music.note"), action: {})
        var buttons: [ArtistDetailLinkButton] = [
            .init(id: "website", label: Text("Website"), icon: Image(systemName: "globe"), action: {}),
            .init(id: "facebook", label: Text("Facebook"), icon: Image("facebook"), scale: 1.15, action: {}),
            .init(id: "instagram", label: Text("Instagram"), icon: Image("instagram"), action: {}),
        ]
        if data.showsSpotify { buttons.append(.init(id: "spotify", label: Text("Spotify"), icon: Image("spotify"), scale: 1.15, action: {})) }
        return ArtistDetailLinksPanel(hasLinks: data.showsLinks, showsPreview: true, appleMusic: music,
            links: buttons, attribution: Text("Bereitgestellt von Apple Music"), topPadding: topPadding) {
            AudioPreviewButton(isPlaying: false, isLoading: false, progress: 0.4,
                label: Text("Vorschau abspielen"), value: Text("12 von 30 Sekunden"), action: {})
        }
    }

    private static func events(_ data: Fixture, margin: CGFloat) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(data.events) { event in
                ArtistDetailConcertRow(
                    data: .init(stage: event.stage, weekday: event.day, time: event.time,
                                isHighlighted: event.isHighlighted),
                    horizontalHighlightBleed: margin, showsDivider: event.id != data.events.last?.id
                ) { EmptyView() }
                    link: { label in Button(action: {}) { label } }
                    savedControl: { EventSavedControlLabel(isSaved: event.isSaved) }
                    chevron: { label in Button(action: {}) { label } }
                    .id(event.id)
            }
        }
    }
}
