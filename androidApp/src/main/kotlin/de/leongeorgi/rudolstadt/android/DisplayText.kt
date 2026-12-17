package de.leongeorgi.rudolstadt.android

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import de.leongeorgi.rudolstadt.android.data.Edition
import de.leongeorgi.rudolstadt.android.data.text
import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

@Composable
internal fun eventDate(event: ProgramOccurrence): String =
    (event.startTimestamp ?: event.knownDateTimestamp)?.let {
        dateTime(it, "EEE d MMM", event.zoneID)
    } ?: stringResource(R.string.unknown_date)

internal fun dateTime(
    value: Double,
    pattern: String,
    zone: String = "Europe/Berlin",
    locale: Locale = Locale.getDefault(),
) =
    Instant.ofEpochMilli((value * 1000).toLong())
        .atZone(ZoneId.of(zone))
        .format(DateTimeFormatter.ofPattern(pattern, locale))

internal fun editionName(edition: Edition, lang: String) = edition.definition.name.text(lang)
