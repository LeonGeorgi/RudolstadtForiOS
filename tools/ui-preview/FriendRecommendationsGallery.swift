import SwiftUI

/// A whole feature area with local fixture items and inert actions; no festival environment required.
@MainActor
enum FriendRecommendationsGallery {
    private struct Item: Identifiable {
        let id: Int
        let title: String
        let activities: [ProfileActivityEntry]
    }

    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let variants: [(String, String, CGFloat, Int, Bool, DynamicTypeSize)] = [
            ("empty", "No recommendations", 390, 0, false, .large),
            ("single", "One recommendation", 390, 1, false, .large),
            ("many", "Many recommendations · wide layout", 700, 16, false, .large),
            ("long-text", "Long names and many activities", 390, 4, true, .large),
            ("accessibility", "Accessibility layout", 390, 4, true, .accessibility2),
        ]
        return variants.map { name, title, width, count, longName, typeSize in
            let content = VStack(alignment: .leading, spacing: 16) {
                Text("Friends · \(title)")
                    .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 20)
                area(count: count, longName: longName, dark: dark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 20)
            .frame(width: width, height: count == 0 ? 220 : 470, alignment: .topLeading)
            .background(dark ? Color(white: 0.08) : Color(white: 0.95))
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.dynamicTypeSize, typeSize)
            .environment(\.locale, Locale(identifier: "de_DE"))
            return ComponentGalleryPage(name: "friends-recommendations-\(name)-\(mode)",
                title: "Recommendations section · \(title) · \(mode)",
                size: CGSize(width: width, height: count == 0 ? 220 : 470), content: AnyView(content), usesHostingView: true)
        }
    }

    private static func area(count: Int, longName: Bool, dark: Bool) -> some View {
        let items = (0..<count).map { index in
            Item(id: index, title: longName ? "La Vespa Cougourdon Ourchestra mit besonderen Gästen" : ["Marla Moya", "Makatumbe", "Duo Ruut"][index % 3],
                 activities: activities(count: longName ? 7 : index % 3 + 1))
        }
        return FriendRecommendationsContent(items: items,
            emptyMessage: Text("Noch keine Empfehlungen aus deinen Freundeslisten.")) {
            Button {} label: {
                FriendSectionLinkLabel(title: Text("Was deinen Freunden gefällt"))
            }.buttonStyle(.plain)
        } tile: { item in
            Button {} label: {
                RecommendationCard(title: item.title, placement: .carousel) {
                    RecommendationArtwork(upperColors: [.orange, .brown, .indigo], lowerColors: [.brown, .indigo]) {
                        ArtistPlaceholderImage(fullImage: true)
                    }
                } activity: {
                    AdaptiveProfileActivityRow(contributions: item.activities,
                        backgroundColor: dark ? .black : .white, accessibilityText: "Beispielaktivitäten")
                }
            }.buttonStyle(.plain)
        }
    }

    private static func activities(count: Int) -> [ProfileActivityEntry] {
        (0..<count).map { index in
            ProfileActivityEntry(id: "friend-\(index)",
                badge: ProfileBadgeData(displayName: ["Maya", "Sam", "Tom"][index % 3],
                    initials: ["MA", "SS", "TM"][index % 3], fillColor: [.pink, .teal, .indigo][index % 3]),
                activity: index.isMultiple(of: 2) ? .savedEvent : .rating(value: 3, iconName: "heart.fill"))
        }
    }
}
