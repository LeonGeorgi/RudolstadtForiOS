package de.leongeorgi.rudolstadt.android

import android.util.Log
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.presentation.NewsViewModel
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

internal class NewsStore(
    private val scope: CoroutineScope,
    private val repository: NewsRepository,
    private val onDownloaded: (List<Long>) -> Unit,
) {
    private val news = NewsViewModel()
    private val mutableRefreshing = MutableStateFlow(false)
    private var job: Job? = null
    private var edition = Edition.current
    private var checkedAt = 0.0
    val state = news.state
    val refreshing = mutableRefreshing.asStateFlow()

    fun select(edition: Edition) {
        job?.cancel()
        job = null
        this.edition = edition
        mutableRefreshing.value = false
        news.present(emptyList(), null, null, null)
        checkedAt = 0.0
        refresh()
    }

    private suspend fun loadBundle() {
        val bundled = readOptionalFestivalData { repository.bundledNews() }
        currentCoroutineContext().ensureActive()
        bundled?.let(news::bundled)
    }

    fun refreshIfStale() {
        if (now() - checkedAt > 180) refresh()
    }

    fun refresh(force: Boolean = false) {
        val current = edition
        if (!current.live || job?.isActive == true) return
        job = scope.launch {
            mutableRefreshing.value = true
            try {
                if (!force && news.current.items.isEmpty()) {
                    val cache = readOptionalFestivalData { repository.cachedNews() }
                    ensureActive()
                    if (cache != null) news.cached(cache)
                    else loadBundle()
                }
                try {
                    val items = repository.refreshNews()
                    ensureActive()
                    if (edition == current) {
                        news.downloaded(items, true)
                        onDownloaded(news.current.items.map { it.newsID })
                    }
                } catch (cancelled: CancellationException) {
                    throw cancelled
                } catch (failure: Exception) {
                    ensureActive()
                    Log.w("FestivalNews", "News refresh failed", failure)
                    if (news.current.items.isEmpty()) loadBundle()
                    news.failed()
                }
            } finally {
                if (edition == current && isActive) {
                    checkedAt = now()
                    mutableRefreshing.value = false
                }
            }
        }
    }
}
