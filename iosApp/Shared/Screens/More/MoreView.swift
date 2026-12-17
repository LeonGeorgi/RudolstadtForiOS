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
            ForEach(data.features.information) { page in
                NavigationLink(value: AppNavigationRoute.festival(.information(page.id))) {
                    Label(page.titles.resolved(), systemImage: page.iconKind)
                }
            }
            NavigationLink(value: AppNavigationRoute.about) { Label("about.title", systemImage: "info") }
            NavigationLink(value: AppNavigationRoute.donation) {
                Label("donations.title", systemImage: "heart")
            }
            NavigationLink(value: AppNavigationRoute.settings) {
                Label("settings.title", systemImage: "gearshape")
            }
            #if os(iOS)
            if dataStore.edition.usesLiveServices {
                NavigationLink(value: AppNavigationRoute.syncStatus) {
                    Label("more.sync.title", systemImage: "icloud")
                }
            }
            #endif
        }
        .navigationTitle("more.title").listStyle(.plain)
    }
}

struct FestivalInformationView: View {
    let page: FestivalInformationPage
    @Environment(\.festivalData) private var data
    var body: some View {
        Group {
            if let content = page.article {
                List {
                    Text(content.displayText)
                    ForEach(page.relatedPlaces.map(FestivalPlaceID.init(coreID:)), id: \.self) { id in
                        if let place = data.stages.first(where: { $0.id == id }) {
                            NavigationLink(
                                value: AppNavigationRoute.stage(id: place.id, highlightedEventId: nil)
                            ) { Text(place.name.resolved()) }
                        }
                    }
                    ForEach(page.links.compactMap(\.native)) { link in
                        if link.openingMode == .inAppBrowser {
                            NavigationLink(link.title.resolved()) { EmbeddedWebView(url: link.destination) }
                        } else {
                            Link(link.title.resolved(), destination: link.destination)
                        }
                    }
                }
            } else if let value = page.webURL, let url = URL(string: value) {
                EmbeddedWebView(url: url)
            }
        }
        .navigationTitle(page.titles.resolved())
    }
}
