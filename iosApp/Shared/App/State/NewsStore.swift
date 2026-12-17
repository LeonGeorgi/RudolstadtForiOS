import Combine
import Foundation
import RudolstadtCore

enum NewsTarget: Equatable {
    case listItem(Int)
    case festivalLink(String)
}

enum NewsDestination {
    case item(NewsItem)
    case loading
    case list
    case unavailable
}

@MainActor final class NewsStore: ObservableObject {
    @Published private(set) var state = NewsState(
        phase: .loading, items: [], source: nil, notice: nil, failure: nil)
    private let service: NewsService?
    private var launchRefresh: Task<Void, Never>?
    var isSupported: Bool { service != nil }
    var source: NewsSource? { state.source }
    var notice: NewsNotice? { state.notice }

    init(service: NewsService? = nil) { self.service = service }

    deinit { launchRefresh?.cancel() }

    func scheduleLaunchRefresh() {
        guard isSupported, !ScreenshotRuntime.isEnabled else { return }
        launchRefresh?.cancel()
        launchRefresh = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            await self?.refreshNewsIfNecessary()
        }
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

    func destination(for target: NewsTarget, hasRefreshed: Bool, locale: Locale = .current) -> NewsDestination
    {
        let id: Int
        let fallback: NewsDestination
        switch target {
        case .listItem(let itemID):
            id = itemID
            fallback = hasRefreshed ? .list : .loading
        case .festivalLink(let rawID):
            guard let itemID = Int(rawID) else { return .unavailable }
            id = itemID
            fallback = .unavailable
        }
        guard state.phase == .ready, let item = state.items.first(where: { $0.id == id }) else {
            return fallback
        }
        if case .festivalLink = target, !item.isInLanguage(locale) { return .unavailable }
        return .item(item)
    }

    func loadBundledScreenshotData() {
        guard let service else { return }
        service.loadBundledScreenshotData()
        state = service.viewModel.current
    }
}
