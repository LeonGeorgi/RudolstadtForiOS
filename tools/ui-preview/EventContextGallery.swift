import SwiftUI

@MainActor
enum EventContextGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let appearance = dark ? "dark" : "light"
        let variants: [(String, String, CGSize, DynamicTypeSize, EventContextPreviewData, Bool)] = [
            ("standard", "Saved concert with friends", CGSize(width: 320, height: 425), .large, .init(
                artistName: "Duo Ruut", time: "Fr 20:00", stageName: "Neumarkt",
                tag: "KONZERT", note: "Wir treffen uns links vor der Bühne.",
                summary: "Zwei Stimmen und eine Kannel verbinden estnische Lieder mit neuen Klängen.",
                rating: .positive(value: 2, iconName: "heart.fill"), isSaved: true, tintColor: .rudolstadt
            ), true),
            ("minimal", "Concert without personal activity", CGSize(width: 320, height: 276), .large, .init(
                artistName: "Marla Moya", time: "Sa 17:00", stageName: "Große Bühne Markt", tintColor: .rudolstadt
            ), false),
            ("accessibility", "Long names and large text", CGSize(width: 348, height: 670), .accessibility2, .init(
                artistName: "La Vespa Cougourdon Ourchestra", time: "So 13:30",
                stageName: "Konzertbühne im Heinepark",
                tag: "KONZERT", note: "Nach dem Workshop direkt zum Heinepark gehen.",
                summary: "Ein Orchester spielt mit Flaschenkürbissen und anderen ungewöhnlichen Instrumenten.",
                rating: .negative(iconName: "questionmark.circle.fill"), tintColor: .rudolstadt
            ), true),
        ]

        return variants.map { name, title, size, typeSize, data, showsFriends in
            let content = EventContextPreviewContent(
                data: data, friendBadges: showsFriends ? friendBadges(dark: dark) : nil
            ) {
                ArtistPlaceholderImage(fullImage: true)
            }
            .frame(width: size.width, height: size.height)
            .background(dark ? .black : .white)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.dynamicTypeSize, typeSize)
            .environment(\.locale, Locale(identifier: "de_DE"))

            return ComponentGalleryPage(
                name: "event-context-\(name)-\(appearance)",
                title: "Concert preview · \(title) · \(appearance)",
                size: size, content: AnyView(content), usesHostingView: true
            )
        }
    }

    private static func friendBadges(dark: Bool) -> SavedProfileBadgeGroup {
        SavedProfileBadgeGroup(
            eventID: 1,
            entries: [
                .init(id: "maya", badge: .init(displayName: "Maya", initials: "MA", fillColor: .pink),
                      activity: .savedEvent),
                .init(id: "sam", badge: .init(displayName: "Sam", initials: "SA", fillColor: .teal),
                      activity: .savedEvent),
            ],
            backgroundColor: dark ? .black : .white,
            accessibilityText: "Maya und Sam",
            style: .plainInline
        )
    }
}
