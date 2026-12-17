package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.news.*
import de.leongeorgi.rudolstadt.state.StateCell

enum class NewsSource {
    REMOTE,
    CACHE,
    BUNDLE,
    SCREENSHOT,
}

enum class NewsNotice(val localizationKey: String) {
    REFRESH_FAILED("news.refresh.failed"),
    STORAGE_FAILED("news.storage.failed"),
    BUNDLED_AFTER_FAILURE("news.refresh.bundle"),
}

data class NewsState(
    val phase: LoadPhase = LoadPhase.LOADING,
    val items: List<NewsMessage> = emptyList(),
    val source: NewsSource? = null,
    val notice: NewsNotice? = null,
    val failure: String? = null,
)

class NewsViewModel {
    private val cell = StateCell(NewsState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (NewsState) -> Unit) = cell.observe(observer)

    fun present(
        items: List<NewsMessage>,
        source: NewsSource?,
        notice: NewsNotice?,
        failure: String?,
    ) {
        cell.set(
            NewsState(
                if (failure == null) LoadPhase.READY else LoadPhase.FAILED,
                items,
                source,
                notice,
                failure,
            )
        )
    }

    private var lastAttempt: Double? = null
    private var running = false
    private var deleting = false
    private var foreground = false
    val foregroundRequested
        get() = foreground

    fun begin(background: Boolean, now: Double, freshDisk: Boolean): NewsRefreshAction {
        if (deleting) return NewsRefreshAction.AVAILABLE
        if (running) {
            if (!background) foreground = true
            return NewsRefreshAction.REUSE
        }
        if (lastAttempt?.let { now - it < 180 } == true || (lastAttempt == null && freshDisk))
            return NewsRefreshAction.AVAILABLE
        lastAttempt = now
        running = true
        foreground = !background
        return NewsRefreshAction.FETCH
    }

    fun finished() {
        running = false
    }

    fun beginDelete(): Boolean {
        if (deleting) return false
        deleting = true
        return true
    }

    fun endDelete(deleted: Boolean) {
        deleting = false
        if (deleted) reset()
    }

    fun reset() {
        running = false
        foreground = false
        lastAttempt = null
        cell.set(NewsState())
    }

    fun hasResult() = current.phase == LoadPhase.READY

    private fun publishService(items: List<NewsMessage>, source: NewsSource?, notice: NewsNotice?) {
        val unique = unique(items)
        cell.set(
            NewsState(
                LoadPhase.READY,
                unique,
                source,
                notice,
            )
        )
    }

    fun cached(items: List<NewsMessage>) {
        publishService(items, NewsSource.CACHE, current.notice)
    }

    fun bundled(items: List<NewsMessage>) {
        publishService(items, NewsSource.BUNDLE, current.notice)
    }

    fun downloadedRecords(
        records: List<NewsRecord>,
        stored: Boolean,
        history: NewsHistoryViewModel,
        language: String,
    ): NewsDelivery {
        val items = unique(records.map { it.message() })
        val baseline = history.initialize(items)
        downloaded(items, stored)
        if (baseline || foregroundRequested) {
            history.remember(items.map { it.newsID })
            return NewsDelivery(items, emptyList())
        }
        // Record ineligible items before the first system handoff, even if the task expires later.
        history.remember(
            items
                .filter { it.newsID in history.current.read || it.languageCode != language }
                .map { it.newsID }
        )
        return NewsDelivery(
            items,
            items.filter { history.notificationEligible(it, language, false) },
        )
    }

    fun downloaded(items: List<NewsMessage>, stored: Boolean) {
        publishService(items, NewsSource.REMOTE, if (stored) null else NewsNotice.STORAGE_FAILED)
    }

    fun failed() {
        cell.set(
            current.copy(
                phase = if (hasResult()) LoadPhase.READY else LoadPhase.FAILED,
                failure = if (hasResult()) null else "apiNotResponding",
                notice =
                    if (hasResult())
                        (if (current.source == NewsSource.BUNDLE) NewsNotice.BUNDLED_AFTER_FAILURE
                        else NewsNotice.REFRESH_FAILED)
                    else current.notice,
            )
        )
    }

    fun unique(items: List<NewsMessage>) = items.distinctBy { it.newsID }
}

data class NewsHistoryState(
    val read: List<Long> = emptyList(),
    val known: List<Long> = emptyList(),
    val initialized: Boolean = false,
)

class NewsHistoryViewModel {
    private val cell = StateCell(NewsHistoryState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (NewsHistoryState) -> Unit) = cell.observe(observer)

    fun restore(read: List<Long>, known: List<Long>, initialized: Boolean) {
        cell.set(NewsHistoryState(read, known, initialized))
    }

    fun setRead(ids: List<Long>) {
        cell.set(current.copy(read = ids))
    }

    fun setKnown(ids: List<Long>) {
        cell.set(current.copy(known = ids))
    }

    fun setInitialized(value: Boolean) {
        cell.set(current.copy(initialized = value))
    }

    fun markRead(ids: List<Long>) {
        cell.set(current.copy(read = (current.read + ids).distinct()))
    }

    fun toggleRead(id: Long) {
        cell.set(
            current.copy(read = if (id in current.read) current.read - id else current.read + id)
        )
    }

    fun remember(ids: List<Long>) {
        cell.set(current.copy(known = (current.known + ids).distinct()))
    }

    fun initialize(items: List<NewsMessage>): Boolean {
        if (current.initialized) return false
        val first = current.known.isEmpty()
        cell.set(
            current.copy(
                initialized = true,
                known = if (first) items.map { it.newsID }.distinct() else current.known,
            )
        )
        return first
    }

    fun notificationEligible(item: NewsMessage, language: String, foreground: Boolean): Boolean =
        !foreground &&
            item.newsID !in current.read &&
            item.newsID !in current.known &&
            item.languageCode == language
}

enum class NewsRefreshAction {
    AVAILABLE,
    REUSE,
    FETCH,
}
