import Foundation
import RudolstadtCore

@MainActor
final class RecommendationStore: KotlinStateStore<RecommendationState> {
    let viewModel: RecommendationViewModel
    private let service: any RecommendationProviding
    private var pendingRefresh: Task<Void, Never>?

    init(service: any RecommendationProviding = RecommendationService()) {
        self.service = service
        let model = RecommendationViewModel()
        viewModel = model
        super.init(current: { model.current }, observe: model.observe)
    }

    deinit {
        pendingRefresh?.cancel()
    }

    func invalidate() {
        pendingRefresh?.cancel()
        pendingRefresh = nil
        _ = viewModel.inputsChanged()
    }

    func schedule(data: FestivalData?, profile: FestivalProfileStore, now: Date) {
        invalidate()
        guard data?.metadata == nil || data?.features.automaticPlanning.value != nil else { return }
        pendingRefresh = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
            await self?.refresh(data: data, profile: profile, now: now)
        }
    }

    func refresh(data: FestivalData?, profile: FestivalProfileStore, now: Date) async {
        let planning = data?.features.automaticPlanning ?? .unsupported
        let token = viewModel.beginCalculation(
            hasProgram: data != nil,
            planning: planning.isSupported ? (planning.value == nil ? .unavailable : .available)
                : (data?.metadata == nil ? .available : .unsupported))
        guard let current = token?.int64Value, let data else { return }
        let service = self.service
        let saved = profile.savedEvents
        let ratings = profile.ratings
        let result = await withTaskGroup(of: RecommendationSnapshot.self) { group in
            group.addTask(priority: .userInitiated) {
                service.buildSnapshot(data: data, savedEventIds: saved, ratings: ratings, now: now)
            }
            return await group.next() ?? RecommendationSnapshot(recommendedEventIds: [], estimatedEventDurations: [:])
        }
        guard !Task.isCancelled else { return }
        update(result, generatedAt: now, token: current, savedEventIDs: saved)
    }

    func update(
        _ snapshot: RecommendationSnapshot, generatedAt: Date, token: Int64? = nil,
        savedEventIDs: [Int] = []
    ) {
        viewModel.complete(
            token: token ?? viewModel.beginRefresh(), result: snapshot,
            now: generatedAt.timeIntervalSince1970, savedEventIDs: KotlinCore.ids(savedEventIDs))
    }
}
