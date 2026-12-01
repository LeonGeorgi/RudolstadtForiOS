import SwiftUI

struct MoreView: View {
    @Environment(\.festivalData) private var data
    @EnvironmentObject private var dataStore: DataStore

    var body: some View {
        List {
            if dataStore.hasNews {
                NavigationLink(value: AppNavigationRoute.newsList) {
                    Label("news.long", systemImage: "megaphone.fill")
                }
            }
            ForEach(data.features.information.value?.pages ?? []) { page in
                NavigationLink(value: AppNavigationRoute.festival(.information(page.id))) {
                    Label(page.title.resolved(), systemImage: page.systemImageName ?? "info.circle")
                }
            }
            NavigationLink(value: AppNavigationRoute.about) { Label("about.title", systemImage: "info") }
            NavigationLink(value: AppNavigationRoute.donation) { Label("donations.title", systemImage: "heart") }
            NavigationLink(value: AppNavigationRoute.settings) { Label("settings.title", systemImage: "gearshape") }
            #if os(iOS)
            if dataStore.edition.usesLiveServices {
                NavigationLink(value: AppNavigationRoute.syncStatus) { Label("more.sync.title", systemImage: "icloud") }
            }
            #endif
        }
        .navigationTitle("more.title").listStyle(.plain).font(.system(size: 18))
    }
}

struct FestivalInformationView: View {
    let page: FestivalInformationPage
    @Environment(\.festivalData) private var data
    var body: some View {
        Group {
            switch page.content {
            case .webPage(let url): EmbeddedWebView(url: url)
            case .article(let content):
                List {
                    Text(content.format == .html ? formatString(content.text.resolved()) : content.text.resolved())
                    ForEach(page.relatedPlaceIDs, id: \.self) { id in
                        if let place = data.stages.first(where: { $0.id == id }) {
                            NavigationLink(value: AppNavigationRoute.stage(id: place.id, highlightedEventId: nil)) { Text(place.name.resolved()) }
                        }
                    }
                    ForEach(page.links) { link in
                        if link.openingMode == .inAppBrowser {
                            NavigationLink(link.title.resolved()) { EmbeddedWebView(url: link.destination) }
                        } else { Link(link.title.resolved(), destination: link.destination) }
                    }
                }
            }
        }.navigationTitle(page.title.resolved())
    }
}

struct FestivalNewsDetailView: View {
    let id: String
    var navigate: ((AppNavigationRoute) -> Void)? = nil
    @EnvironmentObject private var newsStore: NewsStore
    var body: some View {
        Group {
            if newsStore.state.phase == .ready,
               let legacyID = Int(id), let item = newsStore.state.items.first(where: { $0.id == legacyID && $0.isInCurrentLanguage }) {
                NewsItemDetailView(newsItem: item, navigate: navigate)
            } else { Text("news.notification.unavailable") }
        }
        .task { await newsStore.refreshNewsIfNecessary() }
    }
}
