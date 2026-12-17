package de.leongeorgi.rudolstadt.android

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
        news.reset()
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
                if (!force && !news.hasResult()) {
                    val cache = readOptionalFestivalData { repository.cachedNews() }
                    ensureActive()
                    if (cache != null) news.cached(cache)
                    else loadBundle()
                }
                val items = readOptionalFestivalData("News refresh failed") { repository.refreshNews() }
                ensureActive()
                if (edition != current) return@launch
                if (items != null) {
                    news.downloaded(items, true)
                    onDownloaded(news.current.items.map { it.newsID })
                } else {
                    if (force && !news.hasResult()) loadBundle()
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
