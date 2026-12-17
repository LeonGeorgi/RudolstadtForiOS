package de.leongeorgi.rudolstadt.android

import de.leongeorgi.rudolstadt.android.data.Edition
import de.leongeorgi.rudolstadt.android.data.NewsRepository
import de.leongeorgi.rudolstadt.news.NewsMessage
import de.leongeorgi.rudolstadt.presentation.NewsSource
import kotlinx.coroutines.*
import org.junit.Assert.*
import org.junit.Test

class NewsStoreTest {
    private val article = NewsMessage(41L, "de", "", "", "", "", "Festival")
    private val archive = Edition.all.first { it.archive }

    private class Sources : NewsRepository {
        val cache = CompletableDeferred<List<NewsMessage>?>()
        val download = CompletableDeferred<List<NewsMessage>>()
        var requests = 0

        // Simulate a response after cancellation, but bound the wait if an assertion fails.
        private suspend fun <T> Deferred<T>.awaitDespiteCancellation(): T =
            withContext(NonCancellable) { withTimeout(5_000) { await() } }

        override suspend fun bundledNews() = error("Unexpected bundle read")

        override suspend fun cachedNews() = cache.awaitDespiteCancellation()

        override suspend fun refreshNews(): List<NewsMessage> {
            requests++
            return download.awaitDespiteCancellation()
        }
    }

    @Test
    fun cachedItemsStayVisibleUntilOneDownloadReplacesThem() = runBlocking {
        val sources = Sources()
        val delivered = mutableListOf<List<Long>>()
        sources.cache.complete(listOf(article))
        val store = NewsStore(this, sources) { delivered.add(it) }
        store.select(Edition.current)
        yield()
        assertEquals(NewsSource.CACHE, store.state.value.source)
        assertTrue(store.refreshing.value)
        store.refresh(force = true)
        val updated = article.copy(newsID = 42L)
        sources.download.complete(listOf(updated, updated))
        yield()
        assertEquals(1, sources.requests)
        assertEquals(listOf(updated), store.state.value.items)
        assertEquals(NewsSource.REMOTE, store.state.value.source)
        assertEquals(listOf(listOf(42L)), delivered)
        assertFalse(store.refreshing.value)
    }

    @Test
    fun archiveIgnoresLateCacheAndDownloadResults() = runBlocking {
        for (cached in listOf(false, true)) {
            val sources = Sources()
            if (cached) sources.cache.complete(listOf(article))
            val store = NewsStore(this, sources) { fail("Archive must not record live news") }
            store.select(Edition.current)
            yield()
            assertTrue(store.refreshing.value)
            store.select(archive)
            sources.cache.complete(listOf(article))
            sources.download.complete(listOf(article))
            yield()
            assertEquals(if (cached) 1 else 0, sources.requests)
            assertTrue(store.state.value.items.isEmpty())
            assertNull(store.state.value.source)
            assertFalse(store.refreshing.value)
        }
    }
}
