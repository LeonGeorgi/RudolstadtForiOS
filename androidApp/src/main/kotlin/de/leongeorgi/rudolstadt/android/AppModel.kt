package de.leongeorgi.rudolstadt.android

import android.app.Application
import android.util.Log
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.presentation.*
import de.leongeorgi.rudolstadt.profile.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*

internal data class AppState(
    val settings: LocalSettings = LocalSettings(),
    val settingsReady: Boolean = false,
    val settingsFailed: Boolean = false,
    val program: ProgramState = ProgramState(),
    val syncedProfiles: Map<String, ProfileState> = emptyMap(),
) {
    val content
        get() = program.snapshot?.content

    fun withSettings(next: LocalSettings) =
        copy(
            settings = next,
            settingsReady = true,
            settingsFailed = false,
            program = if (settings.edition == next.edition) program else ProgramState(),
        )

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
    private val programs = ProgramLoader(viewModelScope, repository) { program ->
        val previous = state.value.content
        mutableState.update { it.copy(program = program) }
        if (previous !== state.value.content) recalculate()
    }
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
                    mutableState.update { it.withSettings(settings) }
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

    fun scheduleFilter(filter: ScheduleFilter) {
        val edition = state.value.edition.key
        changeSettings { it.copy(scheduleFilters = it.scheduleFilters + (edition to filter.key)) }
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
        recommendations.reset()
        discovery.clearFilters()
        discovery.search("")
        programs.select(state.value.edition)
        news.select(state.value.edition)
    }

    fun onForeground() {
        val current = state.value
        if (!current.settingsReady) return
        if (current.content != null) recalculate()
        programs.refreshIfStale(current.edition, current.program.snapshot)
        news.refreshIfStale()
    }

    fun refresh(force: Boolean = false) {
        val current = state.value
        programs.refresh(current.edition, current.program.snapshot, force)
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
