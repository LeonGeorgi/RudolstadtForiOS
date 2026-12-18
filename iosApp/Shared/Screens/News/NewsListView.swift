import SwiftUI

struct NewsListView: View {
    var allowsPullToRefresh = true
    var openingNotice: LocalizedStringKey?
    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject private var newsStore: NewsStore

    private var notices: [LocalizedStringKey] {
        [openingNotice, newsStore.state.notice.map { LocalizedStringKey($0.localizationKey) }].compactMap { $0 }
    }

    private var visibleItems: [NewsItem] {
        newsStore.state.items.filter(\.isInCurrentLanguage)
    }

    private var displayState: NewsListDisplayState<NewsItem> {
        switch newsStore.state.phase {
        case .ready: .ready(visibleItems)
        case .loading: .loading
        case .failed: .failed
        default: .unavailable
        }
    }

    var body: some View {
        let readIDs = Set(settings.readNews)
        NewsList(
            state: displayState, notices: notices, allowsPullToRefresh: allowsPullToRefresh, readIDs: readIDs,
            onRefresh: { await newsStore.refreshNewsIfNecessary() },
            onToggleRead: { settings.toggleReadState(for: $0) },
            onMarkAllRead: {
                guard newsStore.state.phase == .ready else { return }
                let read = Set(settings.readNews)
                settings.markNewsAsRead(visibleItems.filter { !read.contains($0.id) })
            }
        ) { item, isRead in
            NavigationLink(value: AppNavigationRoute.news(id: item.id)) {
                NewsRowContent(item: item, isRead: isRead)
            }
        }
    }
}

private extension NewsRowContent {
    init(item: NewsItem, isRead: Bool) {
        let summary = item.formattedLongDescription
        self.init(
            title: item.formattedShortDescription, summary: summary.isEmpty ? item.formattedContent : summary,
            timestamp: "\(item.dateAsString) \(item.timeAsString)", isRead: isRead)
    }
}

struct NewsItemCell_Previews: PreviewProvider {
    static var previews: some View {
        NewsRowContent(item: .example, isRead: false).padding().background(Color(.systemGroupedBackground))
    }
}

struct NewsListView_Previews: PreviewProvider {
    static var previews: some View { NewsListView().previewMockEnvironment(suiteName: "NewsListViewPreview") }
}
