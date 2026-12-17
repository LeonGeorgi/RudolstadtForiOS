package de.leongeorgi.rudolstadt.profile

import kotlinx.coroutines.*
import kotlinx.coroutines.sync.Mutex

internal fun accountScope() = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

/** A second account action is ignored even while the first is starting synchronously. */
class AccountActionGate {
    private val gate = Mutex()

    internal fun start(action: () -> Job) {
        if (!gate.tryLock()) return
        try {
            action().invokeOnCompletion { gate.unlock() }
        } catch (failure: Throwable) {
            gate.unlock()
            throw failure
        }
    }
}
