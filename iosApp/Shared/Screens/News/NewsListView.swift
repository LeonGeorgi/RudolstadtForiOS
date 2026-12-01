import SwiftUI

struct NewsListView: View {
    private let allowsPullToRefresh: Bool
    private let openingNotice: LocalizedStringKey?

    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject private var newsStore: NewsStore
    @StateObject private var tipSequencer = TipSequencer(DiscoverabilityTipSequences.newsScreen)

    init(allowsPullToRefresh: Bool = true, openingNotice: LocalizedStringKey? = nil) {
        self.allowsPullToRefresh = allowsPullToRefresh
        self.openingNotice = openingNotice
    }

    private var notices: [LocalizedStringKey] {
        [openingNotice, newsStore.notice.map { LocalizedStringKey($0.rawValue) }].compactMap { $0 }
    }

    private var visibleItems: [NewsItem] {
        guard newsStore.state.phase == .ready else { return [] }
        return newsStore.state.items.filter(\.isInCurrentLanguage)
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
        NewsListScreenContent(
            state: displayState,
            notices: notices,
            allowsPullToRefresh: allowsPullToRefresh,
            isRead: isRead,
            onRefresh: { await newsStore.refreshNewsIfNecessary() },
            onToggleRead: { settings.toggleReadState(for: $0) },
            onMarkAllRead: { settings.markNewsAsRead(visibleItems.filter { !isRead($0) }) }
        ) {
            AppInlineTipView(
                tip: DiscoverabilityTips.newsSwipeReadState,
                currentTipID: tipSequencer.currentTipID,
                arrowEdge: .bottom
            )
        } row: { newsItem in
            NewsItemCell(newsItem: newsItem)
        }
    }

    private func isRead(_ item: NewsItem) -> Bool {
        settings.readNews.contains(item.id)
    }
}

struct NewsListView_Previews: PreviewProvider {
    static var previews: some View {
        NewsListView()
            .previewMockEnvironment(suiteName: "NewsListViewPreview")
    }
}
