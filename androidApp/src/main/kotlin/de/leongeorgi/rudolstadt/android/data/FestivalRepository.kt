package de.leongeorgi.rudolstadt.android.data

import android.content.Context
import android.util.AtomicFile
import android.util.Log
import de.leongeorgi.rudolstadt.loading.RemoteAPI
import de.leongeorgi.rudolstadt.news.*
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.logging.Level
import java.util.logging.Logger
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable internal data class CachedDocument(val timestamp: Double, val content: String)

internal interface NewsRepository {
    suspend fun bundledNews(): List<NewsMessage>
    suspend fun cachedNews(): List<NewsMessage>?
    suspend fun refreshNews(): List<NewsMessage>
}

internal interface ProgramRepository {
    suspend fun bundle(edition: Edition): FestivalContent
    suspend fun cached(edition: Edition): Pair<FestivalContent, Double>?
    suspend fun refresh(edition: Edition): Pair<FestivalContent, Double>
}

internal class FestivalRepository(private val context: Context) : NewsRepository, ProgramRepository {
    private val remote = RemoteAPI()
    private val loader =
        FestivalContentLoader(
            localize = { key, lang ->
                val configuration =
                    android.content.res.Configuration(context.resources.configuration)
                configuration.setLocale(java.util.Locale.forLanguageTag(lang))
                val resources = context.createConfigurationContext(configuration).resources
                val id =
                    when (key) {
                        "park_and_ride.navi.description" ->
                            de.leongeorgi.rudolstadt.android.R.string.park_and_ride_navi_description
                        "park_and_ride.parking.raiffeisenstraße.title" ->
                            de.leongeorgi.rudolstadt.android.R.string
                                .park_and_ride_parking_raiffeisenstrasse_title
                        "park_and_ride.parking.raiffeisenstraße.description" ->
                            de.leongeorgi.rudolstadt.android.R.string
                                .park_and_ride_parking_raiffeisenstrasse_description
                        "park_and_ride.parking.erich-correns-ring.title" ->
                            de.leongeorgi.rudolstadt.android.R.string
                                .park_and_ride_parking_erich_correns_ring_title
                        "park_and_ride.parking.erich-correns-ring.description" ->
                            de.leongeorgi.rudolstadt.android.R.string
                                .park_and_ride_parking_erich_correns_ring_description
                        else -> error("Unknown festival text: $key")
                    }
                resources.getString(id)
            }
        )

    fun close() = remote.close()

    override suspend fun bundle(edition: Edition) = withContext(Dispatchers.IO) { loader.bundled(edition) }

    override suspend fun cached(edition: Edition): Pair<FestivalContent, Double>? =
        withContext(Dispatchers.IO) {
            read("program-${edition.year}")?.let {
                loader.remote(edition, it.content) to it.timestamp
            }
        }

    override suspend fun refresh(edition: Edition): Pair<FestivalContent, Double> =
        withContext(Dispatchers.IO) {
            val payload = remote.festival(API)
            val content = loader.remote(edition, payload)
            val now = System.currentTimeMillis() / 1000.0
            write("program-${edition.year}", CachedDocument(now, payload.sourceJSON))
            content to now
        }

    override suspend fun bundledNews(): List<NewsMessage> =
        withContext(Dispatchers.IO) {
            NewsWire.decodeMessages(
                resourceText("FestivalBackup/${Edition.current.year}_news.json")
            )
        }

    override suspend fun cachedNews(): List<NewsMessage>? =
        withContext(Dispatchers.IO) {
            read("news-${Edition.current.year}")?.let {
                NewsWire.decodeMessages(it.content)
            }
        }

    override suspend fun refreshNews(): List<NewsMessage> =
        withContext(Dispatchers.IO) {
            val records = remote.news(API)
            val now = System.currentTimeMillis() / 1000.0
            val items = records.map { it.message() }
            write("news-${Edition.current.year}", CachedDocument(now, NewsWire.encode(records)))
            items
        }

    private fun file(name: String) = AtomicFile(File(context.cacheDir, "$name.json"))

    private fun read(name: String): CachedDocument? {
        val file = file(name)
        if (!file.baseFile.exists()) return null
        return file.openRead().bufferedReader().use { Json.decodeFromString(it.readText()) }
    }

    private fun write(name: String, value: CachedDocument) {
        val file = file(name)
        var output: FileOutputStream? = null
        try {
            output = file.startWrite()
            output.write(Json.encodeToString(value).encodeToByteArray())
            file.finishWrite(output)
        } catch (failure: IOException) {
            file.failWrite(output)
            Log.w("FestivalData", "Could not cache $name; keeping downloaded data", failure)
        }
    }

    companion object {
        const val API = "https://www.rudolstadt-festival.de/api"
    }
}

internal suspend fun <T> readOptionalFestivalData(
    message: String = "Could not read optional cached or bundled data",
    block: suspend () -> T,
): T? =
    try {
        block()
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (failure: Exception) {
        Logger.getLogger("FestivalData").log(Level.WARNING, message, failure)
        null
    }
