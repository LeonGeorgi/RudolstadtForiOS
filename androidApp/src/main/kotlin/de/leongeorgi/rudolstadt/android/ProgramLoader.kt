package de.leongeorgi.rudolstadt.android

import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.loading.CachePolicy
import de.leongeorgi.rudolstadt.presentation.LoadPhase
import kotlinx.coroutines.*

internal enum class ProgramSource {
    BUNDLE,
    CACHE,
    STALE_CACHE,
    REMOTE,
}

internal data class ProgramSnapshot(
    val content: FestivalContent,
    val source: ProgramSource,
    val updatedAt: Double? = null,
)

internal data class ProgramState(
    val snapshot: ProgramSnapshot? = null,
    val phase: LoadPhase = LoadPhase.LOADING,
) {
    val refreshing
        get() = phase == LoadPhase.LOADING

    val failed
        get() = phase == LoadPhase.FAILED
}

internal class ProgramLoader(
    private val scope: CoroutineScope,
    private val repository: ProgramRepository,
    private val publish: (ProgramState) -> Unit,
) {
    private var job: Job? = null
    private var checkedAt: Double? = null

    fun select(edition: Edition) {
        job?.cancel()
        job = null
        checkedAt = null
        refresh(edition, null)
    }

    fun refreshIfStale(edition: Edition, previous: ProgramSnapshot?) {
        if (CachePolicy.isStale(checkedAt, now())) refresh(edition, previous)
    }

    fun refresh(edition: Edition, previous: ProgramSnapshot?, force: Boolean = false) {
        if (job?.isActive == true) return
        job = scope.launch {
            var visible = previous
            fun show(snapshot: ProgramSnapshot) {
                ensureActive()
                if (snapshot.content.edition != edition) return
                visible = snapshot
                publish(ProgramState(snapshot))
            }

            publish(ProgramState(visible))
            var needsDownload = edition.live
            if (edition.live && !force) {
                val cached = readOptionalFestivalData { repository.cached(edition) }
                ensureActive()
                if (cached != null && cached.first.edition == edition) {
                    needsDownload = CachePolicy.isStale(cached.second, now())
                    val source = if (needsDownload) ProgramSource.STALE_CACHE else ProgramSource.CACHE
                    show(ProgramSnapshot(cached.first, source, cached.second))
                }
            }
            if (visible == null) {
                val bundle = readOptionalFestivalData { repository.bundle(edition) }
                ensureActive()
                if (bundle != null) show(ProgramSnapshot(bundle, ProgramSource.BUNDLE))
            }
            if (needsDownload) {
                val remote = readOptionalFestivalData("Remote refresh failed") {
                    repository.refresh(edition)
                }
                ensureActive()
                if (remote != null && remote.first.edition == edition) {
                    visible = ProgramSnapshot(remote.first, ProgramSource.REMOTE, remote.second)
                } else {
                    checkedAt = now()
                    publish(ProgramState(visible, LoadPhase.FAILED))
                    return@launch
                }
            }
            checkedAt = now()
            publish(ProgramState(visible, if (visible == null) LoadPhase.FAILED else LoadPhase.READY))
        }
    }
}
