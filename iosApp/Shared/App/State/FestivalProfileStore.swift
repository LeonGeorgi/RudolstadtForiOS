import Combine
import Foundation
import OSLog
import RudolstadtCore

@MainActor final class FestivalProfileStore: ObservableObject {
    // MARK: - Constants

    enum Constants {
        static let legacyCacheKey = "festival-profile-cache-v1"
        static let migrationVersion = 1

        nonisolated static func cacheKey(for festivalYear: Int) -> String {
            "festival-profile-cache-\(festivalYear)-v1"
        }

        nonisolated static func legacySavedEventsKey(for festivalYear: Int) -> String {
            "\(festivalYear)/savedEvents"
        }

        nonisolated static func legacyRatingsKey(for festivalYear: Int) -> String {
            "\(festivalYear)/ratings"
        }

        nonisolated static func legacyArtistIconsKey(for festivalYear: Int) -> String {
            "\(festivalYear)/artistIcons"
        }

        nonisolated static func legacyArtistNotesKey(for festivalYear: Int) -> String {
            "\(festivalYear)/artistNotes"
        }
    }

    var state: ProfileState {
        if let ownProfileController, ownProfileController.current.initialized {
            return ownProfileController.current.selections
        }
        return localState
    }
    private var ownProfileController: OwnProfileController?
    var activeOwnerID: String? { ownProfileController?.current.uid }
    // Foundation values are produced only for persistence and native service boundaries.
    var savedEvents: [Int] { state.profile.savedEventIDs.map(\.intValue) }
    var artistNotes: [String: String] { state.notes }
    var badgeName: String { FestivalProfileBadge.normalizedName(state.profile.badgeName) ?? "" }
    var badgeHue: Double { FestivalProfileBadge.resolvedHue(state.profile.badgeHue) }
    let syncStore = FestivalProfileSyncStore()
    let friendProfilesStore = FriendProfilesStore()

    let userDataPolicy: FestivalUserDataPolicy
    let isReadOnly: Bool
    let usesFirebaseSync: Bool
    let archiveSharing: Bool
    private let firebaseDefaults: UserDefaults
    private let persistence: any FestivalProfilePersisting
    private let waitBeforePersisting: @Sendable () async -> Void
    private let now: () -> Date
    private var listeners: [FestivalProfileStoreChange: [() -> Void]] = [:]
    private var cache: FestivalProfileCache
    private var pendingPersistTask: Task<Void, Never>?
    private var localState: ProfileState

    #if os(iOS)
    lazy var firebaseFriends = FirebaseFriendsStore(profile: self)
    lazy var firebaseOwnProfile = FirebaseOwnProfileStore(profile: self, defaults: firebaseDefaults)
    #endif

    init(
        userDefaults: UserDefaults = .standard, readOnlyFestivalYear: Int? = nil,
        archiveFestivalYear: Int? = nil,
        cloudSyncEnabled: Bool = FestivalProfileStore.defaultCloudSyncEnabled,
        now: @escaping () -> Date = { .now }, persistence: (any FestivalProfilePersisting)? = nil,
        userDataPolicy: FestivalUserDataPolicy? = nil,
        waitBeforePersisting: @escaping @Sendable () async -> Void = {
            try? await Task.sleep(for: .milliseconds(250))
        }
    ) {
        let resolvedPersistence: any FestivalProfilePersisting
        if let readOnlyFestivalYear {
            resolvedPersistence = UserDefaultsFestivalProfilePersistence(
                userDefaults: userDefaults, festivalYear: readOnlyFestivalYear, isReadOnly: true)
        } else {
            resolvedPersistence =
                persistence
                ?? UserDefaultsFestivalProfilePersistence(
                    userDefaults: userDefaults, festivalYear: archiveFestivalYear ?? DataStore.year,
                    isArchive: archiveFestivalYear != nil)
        }
        self.archiveSharing = archiveFestivalYear != nil
        let access: FestivalUserDataAccess = readOnlyFestivalYear == nil ? .editable : .readOnly
        self.userDataPolicy =
            userDataPolicy
            ?? FestivalUserDataPolicy(savedEvents: access, artistRatings: access, artistNotes: access)
        self.isReadOnly = readOnlyFestivalYear != nil || self.userDataPolicy.isReadOnly
        #if os(iOS)
        self.usesFirebaseSync = cloudSyncEnabled && !self.isReadOnly && FirebaseFriendsRuntime.isEnabled
        #else
        self.usesFirebaseSync = false
        #endif
        self.firebaseDefaults = userDefaults
        self.now = now
        self.persistence = resolvedPersistence
        self.waitBeforePersisting = waitBeforePersisting
        let cache =
            resolvedPersistence.loadCache()
            ?? FestivalProfileCache(
                currentProfile: resolvedPersistence.loadLegacyOwnerProfile(), sharedProfiles: [],
                migrationVersion: 0, lastSuccessfulRefreshDate: nil, privateStateSerializationData: nil,
                sharedStateSerializationData: nil)
        self.cache = cache
        self.localState = ProfileState(
            profile: cache.currentProfile.domainProfile, changes: cache.currentProfile.domainChanges,
            pending: Set((cache.pendingProfileRecords ?? []).map(\.key)))
        friendProfilesStore.onWatchInputsChange = { [weak self] in self?.notifyWatchInputs() }
        syncStore.onWatchInputsChange = { [weak self] in self?.notifyWatchInputs() }
        applyAcceptedFriendProfiles()
        syncStore.lastSuccessfulRefreshDate = cache.lastSuccessfulRefreshDate

        AppLog.sync.info(
            "Loaded festival profile cache with \(self.savedEvents.count) saved events, \(self.state.ratings.count) ratings, and \(self.acceptedFriendProfiles.count) shared profiles"
        )
    }

    nonisolated static var defaultCloudSyncEnabled: Bool {
        !ScreenshotRuntime.isEnabled
            && ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
            && ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
    }

    deinit {
        pendingPersistTask?.cancel()
    }

    // MARK: - Public API

    func onChange(of change: FestivalProfileStoreChange, perform listener: @escaping () -> Void) {
        listeners[change, default: []].append(listener)
    }

    private func notifyWatchInputs() { listeners[.watchSnapshotInputs]?.forEach { $0() } }

    func toggleSavedEvent(_ event: Event) {
        updateCurrentProfile(ProfileMutation.ToggleSavedEvent(id: event.eventID))
    }

    func isEventSaved(_ eventID: Int) -> Bool { state.saved.contains(KotlinLong(value: Int64(eventID))) }

    func rating(for artistID: Int) -> Int { state.ratings[KotlinLong(value: Int64(artistID))]?.intValue ?? 0 }

    func iconName(forArtistID artistID: Int) -> String? { state.icons[String(artistID)] }

    var acceptedFriendProfiles: [SharedFestivalProfile] { friendProfilesStore.profiles }

    var accountStatus: FestivalProfileAccountStatus { syncStore.accountStatus }

    var ownerBadge: FestivalProfileBadge {
        FestivalProfileBadge.ownerBadge(rawName: badgeName, rawHue: badgeHue)
    }

    func updateBadge(name: String, hue: Double) { updateCurrentProfile(.updateBadge(name: name, hue: hue)) }

    func setArtistRating(for artist: Artist, rating: Int) {
        updateCurrentProfile(
            ProfileMutation.SetArtistRating(id: artist.artistID, rating: Int32(rating)),
            metadataAvailable: artist.isMetadataAvailable)
    }

    func setArtistIcon(for artist: Artist, icon: String) {
        updateCurrentProfile(
            ProfileMutation.SetArtistIcon(id: artist.artistID, iconName: icon),
            metadataAvailable: artist.isMetadataAvailable)
    }

    func noteText(for artist: Artist) -> String? { state.notes[String(artist.id)] }

    func setArtistNote(for artist: Artist, note: String) {
        updateCurrentProfile(
            ProfileMutation.SetArtistNote(id: artist.artistID, text: note),
            metadataAvailable: artist.isMetadataAvailable)
    }

    func setArtistNote(forArtistID artistID: Int, note: String) {
        updateCurrentProfile(ProfileMutation.SetArtistNote(id: Int64(artistID), text: note))
    }

    func refreshFromCloud() {
        #if os(iOS)
        if usesFirebaseSync { firebaseOwnProfile.controller.retry() }
        #endif
    }

    // MARK: - Local State

    // Local persistence access. Mutations stay on the main actor; callers
    // publish and persist at the existing transaction boundaries.
    var cacheSnapshot: FestivalProfileCache { cache }

    private func updateCurrentProfile(_ mutation: ProfileMutation, metadataAvailable: Bool = true) {
        guard !isReadOnly else { return }
        #if os(iOS)
        if usesFirebaseSync {
            guard mutation.permitted(policy: userDataPolicy, metadataAvailable: metadataAvailable) else { return }
            firebaseOwnProfile.controller.mutate(mutation: mutation)
            return
        }
        #endif
        let previous = localState
        let updated = previous.applyingLocalChange(
            mutation: mutation, policy: userDataPolicy, metadataAvailable: metadataAvailable,
            now: now().timeIntervalSince1970, changeID: UUID().uuidString)
        guard updated !== previous else { return }
        localState = updated
        cache.currentProfile.applyDomainProfile(updated.profile)
        cache.currentProfile.changeVersions = Dictionary(
            uniqueKeysWithValues: updated.changes.map { ($0.key, CachedProfileChangeVersion($0.version)) })
        cache.pendingProfileRecords = pendingProfileRecords
        profileChanged(from: previous, to: updated)
        persistCache()
    }

    var pendingProfileRecords: Set<FestivalProfileSyncRecord> {
        Set(localState.pending.compactMap(FestivalProfileSyncRecord.init(key:)))
    }

    func bindFirebaseProfile(_ controller: OwnProfileController) { ownProfileController = controller }

    func profileChanged(from previous: ProfileState, to current: ProfileState) {
        guard previous.profile != current.profile else { return }
        objectWillChange.send()
        if !previous.hasSamePlanningInputs(other: current) {
            listeners[.recommendationInputs]?.forEach { $0() }
            listeners[.watchSnapshotInputs]?.forEach { $0() }
        }
    }

    func persistCache(immediately: Bool = false) {
        guard !isReadOnly, !usesFirebaseSync else { return }
        let cacheSnapshot = cache
        pendingPersistTask?.cancel()
        pendingPersistTask = Task { [persistence, waitBeforePersisting] in
            if !immediately { await waitBeforePersisting() }
            guard !Task.isCancelled else { return }
            persistence.persist(cacheSnapshot)
        }
    }

    func flushPendingPersistence() async { await pendingPersistTask?.value }

    private func applyAcceptedFriendProfiles() {
        #if os(iOS)
        guard !FirebaseFriendsRuntime.isEnabled else { return }
        #endif
        let updatedProfiles = cache.sharedProfiles.map(\.domain)
            .sorted { lhs, rhs in lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending }
        friendProfilesStore.restore(profiles: updatedProfiles)
    }
}
