package de.leongeorgi.rudolstadt.android

import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.presentation.LoadPhase
import java.io.IOException
import kotlinx.coroutines.*
import org.junit.Assert.*
import org.junit.Test

class ProgramLoaderTest {
    private val archive = Edition.all.first { it.archive }
    private val bundled = FestivalContentLoader().bundled(archive)
    private val live = bundled.copy(edition = Edition.current)

    private inner class Sources : ProgramRepository {
        var cache: Pair<FestivalContent, Double>? = null
        var requests = 0
        val download = CompletableDeferred<Pair<FestivalContent, Double>>()

        override suspend fun cached(edition: Edition) = cache

        override suspend fun bundle(edition: Edition): FestivalContent {
            if (edition != archive) throw IOException("No bundle")
            return bundled
        }

        override suspend fun refresh(edition: Edition): Pair<FestivalContent, Double> {
            requests++
            return withContext(NonCancellable) { withTimeout(5_000) { download.await() } }
        }
    }

    @Test
    fun freshCacheAvoidsNetworkAndFailedManualRefreshKeepsItsTimestamp() = runBlocking {
        val source = Sources()
        val time = now()
        source.cache = live to time
        var state = ProgramState()
        val loader = ProgramLoader(this, source) { state = it }
        loader.select(Edition.current)
        yield()
        val cached = ProgramSnapshot(live, ProgramSource.CACHE, time)
        assertEquals(ProgramState(cached, LoadPhase.READY), state)
        assertEquals(0, source.requests)
        loader.refresh(Edition.current, state.snapshot, force = true)
        source.download.completeExceptionally(IOException("offline"))
        yield()
        assertEquals(ProgramState(cached, LoadPhase.FAILED), state)
    }

    @Test
    fun staleCacheIsVisibleUntilReplacedAndConcurrentRefreshIsCoalesced() = runBlocking {
        val source = Sources()
        source.cache = live to 0.0
        var state = ProgramState()
        val loader = ProgramLoader(this, source) { state = it }
        loader.select(Edition.current)
        yield()
        assertEquals(ProgramSource.STALE_CACHE, state.snapshot?.source)
        assertTrue(state.refreshing)
        loader.refresh(Edition.current, state.snapshot)
        source.download.complete(live to 123.0)
        yield()
        assertEquals(1, source.requests)
        assertEquals(ProgramState(ProgramSnapshot(live, ProgramSource.REMOTE, 123.0), LoadPhase.READY), state)
    }

    @Test
    fun noCacheOrBundleAndFailedDownloadLeaveAnExplicitFailure() = runBlocking {
        val source = Sources()
        source.download.completeExceptionally(IOException("offline"))
        var state = ProgramState()
        ProgramLoader(this, source) { state = it }.select(Edition.current)
        yield()
        assertEquals(ProgramState(null, LoadPhase.FAILED), state)
    }

    @Test
    fun switchingEditionsClearsContentAtomicallyAndRejectsLateResults() = runBlocking {
        val source = Sources()
        source.cache = live to 0.0
        var state = AppState().withSettings(LocalSettings())
        val loader = ProgramLoader(this, source) { program ->
            program.snapshot?.let { assertEquals(state.edition, it.content.edition) }
            state = state.copy(program = program)
        }
        loader.select(Edition.current)
        yield()
        assertSame(live, state.content)
        state = state.withSettings(state.settings.copy(edition = archive.key))
        assertEquals(archive, state.edition)
        assertNull(state.content)
        loader.select(archive)
        yield()
        source.download.complete(live to now())
        yield()
        assertSame(bundled, state.content)
        assertEquals(LoadPhase.READY, state.program.phase)
        assertEquals(ProgramSource.BUNDLE, state.program.snapshot?.source)
    }
}
