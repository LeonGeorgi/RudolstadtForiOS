package de.leongeorgi.rudolstadt.festival

import kotlin.concurrent.atomics.AtomicReference
import kotlin.concurrent.atomics.ExperimentalAtomicApi
import kotlin.math.floor
import kotlin.time.Instant
import kotlinx.datetime.*
import kotlinx.serialization.Serializable

@Serializable data class EventDuration(val minutes: Int, val isEstimated: Boolean)

object DurationResolver {
    fun withDurations(events: List<ProgramOccurrence>): List<ProgramOccurrence> {
        val durations = resolve(events)
        return events.map { event ->
            val duration = durations[event.eventID]
            if (event.eventDuration != null || duration == null) event
            else event.copy(eventDuration = duration)
        }
    }

    fun resolve(events: List<ProgramOccurrence>): Map<Long, EventDuration> {
        val durations =
            events
                .mapNotNull { event ->
                    event.eventDuration?.let { event.eventID to it }
                }
                .toMap()
                .toMutableMap()
        val stages =
            events
                .filter { it.startTimestamp != null && it.stage.isMetadataAvailable }
                .groupBy { it.stage.placeKey }
        val latestFirst =
            compareByDescending<ProgramOccurrence> { it.startTimestamp }
                .thenByDescending { it.eventID }
        for (stage in stages.values) {
            var nextStart: Double? = null
            for (event in stage.sortedWith(latestFirst)) {
                val start = requireNotNull(event.startTimestamp)
                if (event.eventDuration == null) {
                    val minutes = estimate(nextStart?.let { (it - start) / 60 })
                    if (minutes > 0) durations[event.eventID] = EventDuration(minutes, true)
                }
                nextStart = start
            }
        }
        return durations
    }

    private fun estimate(gap: Double?): Int =
        when {
            gap == null || gap <= 0 || gap > 300 -> 60
            gap < 60 -> gap.toInt()
            else -> (floor(gap / 60) * 30).toInt().coerceIn(60, 90)
        }
}

object FestivalTime {
    // Kotlin/Native resolves IANA zones from tzdata files. Share immutable rules
    // across events and threads instead of reopening those files for every label.
    @OptIn(ExperimentalAtomicApi::class)
    private val zones = AtomicReference<Map<String, TimeZone>>(emptyMap())

    @OptIn(ExperimentalAtomicApi::class)
    internal fun timeZone(id: String): TimeZone {
        zones.load()[id]?.let {
            return it
        }
        val resolved = TimeZone.of(id)
        while (true) {
            val current = zones.load()
            current[id]?.let {
                return it
            }
            if (zones.compareAndSet(current, current + (id to resolved))) return resolved
        }
    }

    private val sourcePatterns =
        mapOf(
            "yyyy-MM-dd HH:mm:ss" to Regex("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}"),
            "yyyy-MM-dd HH:mm" to Regex("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}"),
            "yyyy-MM-dd'T'HH:mm" to Regex("\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}"),
            "yyyy-MM-dd" to Regex("\\d{4}-\\d{2}-\\d{2}"),
            "dd.MM.yyyy" to Regex("(\\d{2})\\.(\\d{2})\\.(\\d{4})"),
            "dd.MM.yyyy HH:mm" to Regex("(\\d{2})\\.(\\d{2})\\.(\\d{4}) (\\d{2}):(\\d{2})"),
        )
    private val apiTimePattern = Regex("(.+)\\.(\\d{6})")

    fun parse(value: String, pattern: String, zone: String): Double? =
        try {
            val sourcePattern = requireNotNull(sourcePatterns[pattern])
            require(sourcePattern.matches(value))
            val dateTime =
                when (pattern) {
                    "yyyy-MM-dd HH:mm:ss" -> LocalDateTime.parse(value.replace(' ', 'T'))
                    "yyyy-MM-dd" -> LocalDate.parse(value).atTime(0, 0)
                    "yyyy-MM-dd HH:mm" -> LocalDateTime.parse(value.replace(' ', 'T'))
                    "yyyy-MM-dd'T'HH:mm" -> LocalDateTime.parse(value)
                    "dd.MM.yyyy",
                    "dd.MM.yyyy HH:mm" -> {
                        val match = sourcePattern.matchEntire(value)
                        requireNotNull(match)
                        val p = match.groupValues
                        LocalDate(p[3].toInt(), p[2].toInt(), p[1].toInt())
                            .atTime(
                                if (p.size > 4) p[4].toInt() else 0,
                                if (p.size > 5) p[5].toInt() else 0,
                            )
                    }
                    else ->
                        throw IllegalArgumentException("Unsupported source date pattern: $pattern")
                }
            val tz = timeZone(zone)
            val instant = dateTime.toInstant(tz)
            if (instant.toLocalDateTime(tz) != dateTime) null else instant.epochSeconds.toDouble()
        } catch (_: IllegalArgumentException) {
            null
        }

    fun apiTime(value: String, zone: String): Double? {
        val match = apiTimePattern.matchEntire(value) ?: return null
        return parse(match.groupValues[1], "yyyy-MM-dd HH:mm:ss", zone)
            ?.plus(match.groupValues[2].toDouble() / 1_000_000)
    }

    fun local(seconds: Double, zone: String): LocalDateTime = local(seconds, timeZone(zone))

    internal fun local(seconds: Double, zone: TimeZone): LocalDateTime =
        Instant.fromEpochMilliseconds((seconds * 1000).toLong()).toLocalDateTime(zone)
}
