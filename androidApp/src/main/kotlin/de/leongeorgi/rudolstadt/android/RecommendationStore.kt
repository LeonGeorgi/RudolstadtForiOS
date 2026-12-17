package de.leongeorgi.rudolstadt.android

import android.util.Log
import de.leongeorgi.rudolstadt.android.data.FestivalContent
import de.leongeorgi.rudolstadt.planning.ProgramRecommendations
import de.leongeorgi.rudolstadt.presentation.RecommendationViewModel
import de.leongeorgi.rudolstadt.profile.ProfileState
import kotlinx.coroutines.*

internal class RecommendationStore(private val scope: CoroutineScope) {
    private val model = RecommendationViewModel()
    private var job: Job? = null
    val state = model.state

    fun reset() {
        job?.cancel()
        job = null
        model.reset()
    }

    fun recalculate(content: FestivalContent?, profile: ProfileState) {
        job?.cancel()
        model.inputsChanged()
        if (content == null) return
        if (!content.edition.programRules.automaticPlanning) {
            model.disable()
            return
        }
        job = scope.launch {
            delay(180)
            val token = model.beginRefresh()
            val context = currentCoroutineContext()
            try {
                val result =
                    withContext(Dispatchers.Default) {
                        val planning = content.prepared.planning ?: return@withContext emptyList()
                        ProgramRecommendations.build(
                            content.program,
                            profile.profile.savedEventIDs,
                            profile.ratings,
                            now(),
                            planning.eligibleIDs,
                            planning,
                        ) {
                            !context.isActive
                        }
                    }
                // Android reflects unsaved concerts immediately during recalculation.
                model.complete(token, result, now(), savedEventIDs = emptyList())
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (failure: Exception) {
                Log.e("Planning", "Could not calculate recommendations", failure)
                model.unavailable()
            }
        }
    }
}
