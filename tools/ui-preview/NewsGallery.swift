import SwiftUI

@MainActor
enum NewsGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        let entries = NewsExample.entries
        let cases: [(String, String, AnyView)] = [
            ("list", "List · unread and read", AnyView(NewsListGalleryScreen(state: .ready(entries)))),
            ("list-cached", "List · bundled backup", AnyView(NewsListGalleryScreen(
                state: .ready(entries), notices: ["news.refresh.bundle"]))),
            ("list-empty", "List · empty", AnyView(NewsListGalleryScreen(state: .ready([])))),
            ("list-loading", "List · loading", AnyView(NewsListGalleryScreen(state: .loading))),
            ("list-failed", "List · failed to load", AnyView(NewsListGalleryScreen(state: .failed))),
            ("article", "Article · text", AnyView(NewsArticleGalleryScreen(example: entries[1]))),
            ("article-related", "Article · video, artist and stage", AnyView(NewsArticleGalleryScreen(example: entries[0]))),
        ]
        return cases.map { name, title, content in
            ComponentGalleryPage(name: "news-\(name)-\(mode)", title: "News · \(title) · \(mode)",
                                 size: CGSize(width: 390, height: 844),
                                 content: AnyView(content
                                     .environment(\.colorScheme, dark ? .dark : .light)
                                     .environment(\.locale, Locale(identifier: "de_DE"))),
                                 usesHostingView: true)
        }
    }
}

private struct NewsExample: Identifiable, Hashable {
    let id: Int
    let title: String
    let summary: String
    let article: String
    let timestamp: String
    var hasRelatedContent = false

    static let entries: [Self] = [
        .init(id: 1, title: "Ein Abend auf dem Neumarkt",
              summary: "Duo Ruut spielt im Herzen der Altstadt.",
              article: "Zwei Stimmen und ein Instrument verbinden alte estnische Lieder mit neuen Klängen. Das Konzert auf dem Neumarkt beginnt um 20 Uhr.",
              timestamp: "03.07.2026 10:15", hasRelatedContent: true),
        .init(id: 2, title: "Zu Fuß durchs Festival",
              summary: "Die Bühnen in der Altstadt sind gut zu Fuß zu erreichen.",
              article: "Zwischen den Konzerten bleibt Zeit für einen Spaziergang durch die Altstadt. Die Wege zu den Spielorten sind ausgeschildert. Plane für die Strecke zum Heinepark etwas mehr Zeit ein.",
              timestamp: "02.07.2026 09:30"),
        .init(id: 3, title: "Programm für den Sonntag",
              summary: "Alle Konzerte und Spielorte stehen im Tagesplan.",
              article: "Den Tagesplan findest du in der Programmübersicht.",
              timestamp: "01.07.2026 14:20"),
    ]
}

private struct NewsListGalleryScreen: View {
    let state: NewsListDisplayState<NewsExample>
    var notices: [LocalizedStringKey] = []
    @State private var readIDs: Set<Int> = [2]
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    var body: some View {
        if showsNavigation {
            NavigationStack {
                screen.navigationDestination(for: NewsExample.self) { example in
                    NewsArticleGalleryScreen(example: example, wrapsInNavigation: false)
                        .onAppear { readIDs.insert(example.id) }
                }
            }
        } else {
            screen
        }
    }

    private var screen: some View {
        NewsListScreenContent(state: state, notices: notices, showsNavigation: showsNavigation,
            isRead: { readIDs.contains($0.id) }, onRefresh: {}, onToggleRead: { item in
                if readIDs.contains(item.id) {
                    readIDs.remove(item.id)
                } else {
                    readIDs.insert(item.id)
                }
            }, onMarkAllRead: {
                if case .ready(let items) = state {
                    readIDs.formUnion(items.map(\.id))
                }
            }) {
            EmptyView()
        } row: { item in
            NewsListItemLink(id: item.id) {
                NavigationLink(value: item) {
                    NewsRowContent(title: item.title, summary: item.summary, timestamp: item.timestamp,
                                   isRead: readIDs.contains(item.id))
                }
                .allowsHitTesting(showsNavigation)
            }
        }
    }
}

private struct NewsArticleGalleryScreen: View {
    let example: NewsExample
    var wrapsInNavigation = true
    @Environment(\.galleryShowsNavigation) private var showsNavigation

    var body: some View {
        if wrapsInNavigation && showsNavigation {
            NavigationStack { content }
        } else {
            content
        }
    }

    private var content: some View {
        NewsArticleContent(
            id: example.id, title: example.title, timestamp: example.timestamp,
            showsNavigation: showsNavigation,
            subtitle: Text(example.summary).font(.title3.bold()),
            article: Text(example.article),
            videos: example.hasRelatedContent ? videoPreview : nil,
            artists: example.hasRelatedContent ? artistLink : nil,
            stages: example.hasRelatedContent ? stageLink : nil
        )
        .navigationDestination(for: String.self) { label in
            Text("Lokales Navigationsbeispiel").foregroundStyle(.secondary).navigationTitle(label)
        }
    }

    private var videoPreview: some View {
        VideoPreviewFrame(backgroundColor: .secondary.opacity(0.12),
                          borderColor: .secondary.opacity(0.3), cornerRadius: 22) {
            VideoPreviewLabel(title: Text("youtube.video.load")) {
                VideoPreviewPlaceholder(backgroundColor: .secondary.opacity(0.12))
            }
        }
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }

    private var artistLink: some View {
        NavigationLink(value: "Duo Ruut") {
            NewsArticleArtistRow(title: "Duo Ruut", countryAndFlags: "Estland 🇪🇪", tags: "Folk") {
                ArtistPlaceholderImage()
                    .frame(width: FestivalListRowStyle.imageWidth, height: FestivalListRowStyle.imageHeight)
                    .clipShape(RoundedRectangle(cornerRadius: FestivalListRowStyle.imageCornerRadius))
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(showsNavigation)
        .padding(.bottom, 4)
    }

    private var stageLink: some View {
        NavigationLink("Neumarkt", value: "Neumarkt")
            .allowsHitTesting(showsNavigation)
            .padding(.bottom, 2)
    }
}
