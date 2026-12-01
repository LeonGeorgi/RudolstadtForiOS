import Combine
import Foundation
import RudolstadtCore

enum NewsNotificationDestination {
    case item(NewsItem)
    case loading
    case list
}

@MainActor
final class NewsStore: ObservableObject {
    @Published private(set) var state = NewsState(phase: .loading, items: [], source: nil, notice: nil, failure: nil)
    private let service: NewsService?
    var isSupported: Bool { service != nil }
    var source: NewsSource? { state.source.flatMap(NewsSource.init(core:)) }
    var notice: NewsNotice? { state.notice.flatMap(NewsNotice.init(rawValue:)) }

    init(service: NewsService? = nil) {
        self.service = service
    }

    func loadCachedNewsIfAvailable() {
        guard let service else { return }
        _ = service.loadCachedNews()
        state = service.viewModel.current
    }

    func refreshNewsIfNecessary() async {
        guard !ScreenshotRuntime.isEnabled, let service else { return }
        _ = await service.refreshNewsIfNecessary()
        guard !Task.isCancelled else { return }
        state = service.viewModel.current
    }

    func notificationDestination(id: Int, hasRefreshed: Bool) -> NewsNotificationDestination {
        if state.phase == .ready, let item = state.items.first(where: { $0.id == id }) {
            return .item(item)
        }
        return hasRefreshed ? .list : .loading
    }

    func loadBundledScreenshotData() {
        guard let service else { return }
        service.loadBundledScreenshotData()
        state = service.viewModel.current
    }
}
