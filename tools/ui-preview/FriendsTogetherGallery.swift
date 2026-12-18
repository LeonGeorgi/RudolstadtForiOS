import SwiftUI

@MainActor
enum FriendsTogetherGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let variants: [(String, String, [FriendsTogetherExample], DynamicTypeSize, CGFloat)] = [
            ("grid", "Two-column grid", examples, .large, 844),
            ("empty", "No recommendations", [], .large, 844),
            ("accessibility", "Single column · large text", Array(examples.prefix(2)), .accessibility2, 940),
        ]
        return variants.map { name, title, items, typeSize, height in
            let content = FriendsTogetherGalleryScreen(items: items)
                .environment(\.colorScheme, dark ? .dark : .light)
                .environment(\.dynamicTypeSize, typeSize)
                .environment(\.locale, Locale(identifier: "de"))
            return ComponentGalleryPage(name: "friends-together-\(name)-\(mode)",
                title: "Friends recommendations · \(title) · \(mode)", size: CGSize(width: 390, height: height),
                content: AnyView(content), usesHostingView: true)
        }
    }

    private static let examples: [FriendsTogetherExample] = [
        .init(id: 1, title: "La Vespa Cougourdon Ourchestra", color: .teal, friendCount: 5),
        .init(id: 2, title: "Duo Ruut", color: .indigo, friendCount: 1),
        .init(id: 3, title: "Antti Paalanen", color: .brown, friendCount: 3),
        .init(id: 4, title: "Makatumbe", color: .purple, friendCount: 2),
    ]
}

private struct FriendsTogetherExample: Identifiable {
    let id: Int
    let title: String
    let color: Color
    let friendCount: Int
}

private struct FriendsTogetherGalleryScreen: View {
    let items: [FriendsTogetherExample]
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    var body: some View {
        if #available(macOS 13.0, *), showsNavigation {
            NavigationStack {
                FriendRecommendationListContent(items: items) { item in
                    NavigationLink(value: item.id) { card(item) }
                }
                .navigationTitle("friends.recommendations.title")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .navigationDestination(for: Int.self) { id in
                    Text("Local navigation example")
                        .navigationTitle(items.first { $0.id == id }?.title ?? "")
                }
            }
        } else {
            FriendRecommendationListContent(items: items) { item in card(item) }
        }
    }

    private func card(_ item: FriendsTogetherExample) -> some View {
        let names = ["Maya", "Sam", "Tom", "Yuki", "Lea"]
        let colors: [Color] = [.pink, .teal, .purple, .green, .orange]
        let activities = (0..<item.friendCount).map { index in
            ProfileActivityEntry(id: String(index),
                badge: .init(displayName: names[index], initials: String(names[index].prefix(2)).uppercased(),
                             fillColor: colors[index]),
                activity: index.isMultiple(of: 2) ? .savedEvent : .rating(value: 3, iconName: "heart.fill"))
        }
        return RecommendationCard(title: item.title, placement: .grid) {
            RecommendationArtwork(upperColors: [item.color, .black], lowerColors: [.black, item.color]) {
                ArtistPlaceholderImage(fullImage: true)
            }
        } activity: {
            AdaptiveProfileActivityRow(contributions: activities, backgroundColor: .white,
                accessibilityText: activities.map(\.badge.displayName).joined(separator: ", "))
        }
    }
}
