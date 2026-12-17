package de.leongeorgi.rudolstadt.android

import android.app.Application
import android.util.Log
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.loading.*
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*

internal data class AppState(
    val settings: LocalSettings = LocalSettings(),
    val settingsReady: Boolean = false,
    val settingsFailed: Boolean = false,
    val content: FestivalContent? = null,
    val refreshing: Boolean = false,
    val loadFailed: Boolean = false,
    val refreshFailed: Boolean = false,
    val source: String = "bundledBackup",
    val updatedAt: Double? = null,
    val syncedProfiles: Map<String, ProfileState> = emptyMap(),
) {
    val edition
        get() = Edition.find(settings.edition)

    val profile: ProfileState
        get() = syncedProfiles[edition.key] ?: ProfileState(settings.profile(edition.key))
}

internal class AppModel(application: Application) : AndroidViewModel(application) {
    val friends = FirebaseFriends(application)
    val maps = OfflineMapSession(application)
    private val store = application.localSettings
    private val repository = FestivalRepository(application)
    private val mutableState = MutableStateFlow(AppState())
    val state = mutableState.asStateFlow()
    val discovery = DiscoveryViewModel()
    val recommendations = RecommendationStore(viewModelScope)
    val news = NewsStore(viewModelScope, repository) { ids ->
        changeSettings { it.copy(knownNews = it.knownNews + ids, newsBaseline = true) }
    }
    private val messages = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
    val storageErrors = messages.asSharedFlow()
    private var settingsJob: Job? = null
    private var loadJob: Job? = null
    private val generation = RefreshGeneration()
    private var checkedAt = 0.0
    val ownProfile =
        FirebaseOwnProfile(application, friends, viewModelScope) {
            profileChanged(Edition.current, it)
        }
    private val archiveProfiles = mutableMapOf<String, FirebaseOwnProfile>()
    val accountDeletion =
        AccountDeletionController(friends, ownProfile.controller, friends.accountActions)

    init {
        readSettings()
    }

    private fun profileChanged(edition: Edition, value: OwnProfileSyncState) {
        if (!value.initialized) return
        val old = mutableState.value
        mutableState.update {
            it.copy(syncedProfiles = it.syncedProfiles + (edition.key to value.selections))
        }
        if (edition == Edition.current) {
            friends.controller.syncProfile(
                value.profile,
                value.uid,
                value.phase == OwnProfilePhase.READY,
            )
        }
        if (
            edition == state.value.edition &&
                old.content != null &&
                !old.profile.hasSamePlanningInputs(value.selections)
        ) {
            recalculate()
        }
    }

    fun readSettings() {
        settingsJob?.cancel()
        mutableState.update { it.copy(settingsFailed = false) }
        settingsJob = viewModelScope.launch {
            try {
                store.data.collect { settings ->
                    val old = mutableState.value
                    mutableState.update {
                        it.copy(settings = settings, settingsReady = true, settingsFailed = false)
                    }
                    if (!old.settingsReady || old.settings.edition != settings.edition) {
                        val edition = Edition.find(settings.edition)
                        if (!old.settingsReady) {
                            for (archive in Edition.all) {
                                if (archive.archive && archive.supportsFirebaseFriends &&
                                    archive.key in settings.ownProfileSync
                                ) profileSync(archive)
                            }
                        }
                        if (edition.archive && edition.supportsFirebaseFriends) profileSync(edition)
                        val archiveEdition =
                            edition.friendsEdition.takeIf {
                                edition.supportsFirebaseFriends && edition.archive
                            }
                        friends.controller.showArchive(archiveEdition)
                        loadEdition()
                        configureNewsNotifications(
                            getApplication(),
                            settings.newsNotifications && edition.live,
                        )
                    } else if (!old.profile.hasSamePlanningInputs(state.value.profile)) {
                        recalculate()
                    }
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                Log.e("PersonalData", "Could not read local personal data", failure)
                mutableState.update { it.copy(settingsFailed = true) }
            }
        }
    }

    fun changeSettings(change: (LocalSettings) -> LocalSettings) {
        viewModelScope.launch {
            try {
                store.updateData(change)
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                Log.e("PersonalData", "Could not persist local personal data", failure)
                messages.emit(Unit)
            }
        }
    }

    fun mutate(mutation: ProfileMutation) {
        val edition = mutableState.value.edition
        if (!edition.editable || !mutableState.value.settingsReady) return
        if (mutation is ProfileMutation.SetArtistNote && !edition.notesEditable) return
        if (edition.supportsFirebaseFriends) {
            profileSync(edition).mutate(mutation)
            return
        }
        changeSettings { settings ->
            settings.copy(
                profiles =
                    settings.profiles +
                        (edition.key to
                            ProfileReducer.apply(settings.profile(edition.key), mutation))
            )
        }
    }

    fun profileSync(edition: Edition): OwnProfileController =
        if (edition == Edition.current) ownProfile.controller
        else
            archiveProfiles
                .getOrPut(edition.key) {
                    FirebaseOwnProfile(getApplication(), friends, viewModelScope, edition) {
                        profileChanged(edition, it)
                    }
                }
                .controller

    fun saveEvent(id: Long) = mutate(ProfileMutation.ToggleSavedEvent(id))

    fun rate(id: Long, rating: Int) = mutate(ProfileMutation.SetArtistRating(id, rating))

    fun note(id: Long, text: String) = mutate(ProfileMutation.SetArtistNote(id, text = text))

    fun selectEdition(key: String) = changeSettings { it.copy(edition = Edition.find(key).key) }

    fun scheduleFilter(filter: String) {
        val edition = state.value.edition.key
        changeSettings { it.copy(scheduleFilters = it.scheduleFilters + (edition to filter)) }
    }

    fun markRead(id: Long) = changeSettings { it.copy(readNews = it.readNews + id) }

    fun toggleRead(id: Long) = changeSettings { settings ->
        settings.copy(
            readNews =
                if (id in settings.readNews) settings.readNews - id else settings.readNews + id
        )
    }

    fun markAllRead() {
        val ids = news.state.value.items.map { it.newsID }
        changeSettings { it.copy(readNews = it.readNews + ids) }
    }

    fun notifications(enabled: Boolean) {
        changeSettings { it.copy(newsNotifications = enabled) }
        configureNewsNotifications(getApplication(), enabled && mutableState.value.edition.live)
    }

    private fun loadEdition() {
        loadJob?.cancel()
        loadJob = null
        generation.begin()
        recommendations.reset()
        mutableState.update {
            it.copy(
                content = null,
                loadFailed = false,
                refreshFailed = false,
                updatedAt = null,
                refreshing = false,
            )
        }
        discovery.clearFilters()
        discovery.search("")
        checkedAt = 0.0
        refresh()
        news.select(state.value.edition)
    }

    fun onForeground() {
        if (state.value.content != null) recalculate()
        if (state.value.settingsReady && now() - checkedAt > CachePolicy.maximumAgeSeconds)
            refresh()
        if (state.value.settingsReady) news.refreshIfStale()
    }

    fun refresh(force: Boolean = false) {
        if (loadJob?.isActive == true) return
        val edition = mutableState.value.edition
        val token = generation.begin()
        loadJob = viewModelScope.launch {
            mutableState.update {
                it.copy(refreshing = true, refreshFailed = false, loadFailed = false)
            }
            try {
                var cached: Pair<FestivalContent, Double>? = null
                if (edition.live && !force) {
                    cached = readOptionalFestivalData { repository.cached(edition) }
                    cached?.let {
                        publish(
                            token,
                            it.first,
                            if (CachePolicy.isStale(it.second, now())) "staleCache" else "cache",
                            it.second,
                        )
                    }
                }
                if (mutableState.value.content == null) {
                    val bundle = readOptionalFestivalData { repository.bundle(edition) }
                    if (bundle != null) {
                        publish(
                            token,
                            bundle,
                            when {
                                edition.archive -> "bundledArchive"
                                edition.experimental -> "bundledExperiment"
                                else -> "bundledBackup"
                            },
                            null,
                        )
                    }
                }
                if (edition.live && (force || cached == null || CachePolicy.isStale(cached.second, now()))) {
                    try {
                        val (content, time) = repository.refresh(edition)
                        publish(token, content, "remote", time)
                    } catch (cancelled: CancellationException) {
                        throw cancelled
                    } catch (failure: Exception) {
                        Log.w("FestivalData", "Remote refresh failed", failure)
                        if (generation.isCurrent(token))
                            mutableState.update { it.copy(refreshFailed = true) }
                    }
                }
                if (generation.isCurrent(token))
                    mutableState.update { it.copy(loadFailed = it.content == null) }
            } finally {
                if (generation.isCurrent(token)) {
                    checkedAt = now()
                    mutableState.update { it.copy(refreshing = false) }
                }
            }
        }
    }

    private fun publish(token: Long, content: FestivalContent, source: String, time: Double?) {
        if (!generation.isCurrent(token) || content.edition.key != state.value.edition.key) return
        mutableState.update { it.copy(content = content, source = source, updatedAt = time) }
        recalculate()
    }

    private fun recalculate() {
        val current = state.value
        recommendations.recalculate(current.content, current.profile)
    }

    override fun onCleared() {
        accountDeletion.close()
        friends.close()
        ownProfile.close()
        archiveProfiles.values.forEach { it.close() }
        maps.close()
        repository.close()
        super.onCleared()
    }
}

internal fun now() = System.currentTimeMillis() / 1000.0
