import Foundation
import RudolstadtCore

extension ProfileState: @unchecked @retroactive Sendable {}

@MainActor
final class RecommendationStore: KotlinStateStore<RecommendationState> {
    let viewModel: RecommendationViewModel
    private var pendingRefresh: Task<Void, Never>?

    init() {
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
        guard data?.canCalculateRecommendations != false else { return }
        pendingRefresh = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(180)) } catch { return }
            await self?.refresh(data: data, profile: profile, now: now)
        }
    }

    func refresh(data: FestivalData?, profile: FestivalProfileStore, now: Date) async {
        guard let data else { return viewModel.reset() }
        guard data.canCalculateRecommendations else { return viewModel.disable() }

        let token = viewModel.beginRefresh()
        let input = profile.state
        let ids = await withTaskGroup(of: [KotlinLong].self) { group in
            group.addTask(priority: .userInitiated) {
                data.recommendedEventIDs(for: input, now: now)
            }
            return await group.next()
        }
        guard !Task.isCancelled, let ids else { return }
        viewModel.complete(
            token: token, ids: ids, now: now.timeIntervalSince1970,
            savedEventIDs: input.profile.savedEventIDs)
    }
}

extension FestivalData {
    fileprivate var canCalculateRecommendations: Bool { metadata == nil || features.planning != nil }

    func recommendedEventIDs(for profile: ProfileState, now: Date) -> [KotlinLong] {
        guard canCalculateRecommendations else { return [] }
        let planning = features.planning
        let transfers: any TransferSource = planning ?? TransferEstimator(stages: stages, matrix: walkingDistanceMatrix)
        return ProgramRecommendations.shared.build(
            program: coreProgram, saved: profile.profile.savedEventIDs, ratings: profile.ratings,
            now: now.timeIntervalSince1970, eligibleIDs: planning?.eligibleIDs,
            transfer: transfers, cancelled: { KotlinBoolean(bool: Task.isCancelled) })
    }
}
