@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*

@Composable
internal fun ArtistRow(
    artist: ProgramArtist,
    modifier: Modifier = Modifier,
    colors: ListItemColors = ListItemDefaults.colors(),
    onClick: (() -> Unit)? = null,
) {
    val app = LocalApp.current
    var rating by remember(artist.artistID) { mutableStateOf(false) }
    ListItem(
        colors = colors,
        modifier =
            modifier.combinedClickable(
                onClick = { onClick?.invoke() ?: app.artist(artist.artistID) },
                onLongClick = {
                    if (app.state.edition.editable && artist.isMetadataAvailable) rating = true
                },
            ),
        headlineContent = { Text(artist.name) },
        supportingContent = { Text(artist.countries(language)) },
        leadingContent = {
            ArtistPhoto(artist, Modifier.size(56.dp).clip(MaterialTheme.shapes.medium))
        },
        trailingContent = {
            if (app.state.edition.editable && artist.isMetadataAvailable)
                IconButton(onClick = { rating = true }) { ArtistRating(artist.artistID, true) }
            else ArtistRating(artist.artistID)
        },
    )
    if (rating) RatingSheet(artist) { rating = false }
}

internal fun segmentedListShape(first: Boolean, last: Boolean): RoundedCornerShape {
    val top = if (first) 20.dp else 5.dp
    val bottom = if (last) 20.dp else 5.dp
    return RoundedCornerShape(topStart = top, topEnd = top, bottomStart = bottom, bottomEnd = bottom)
}

internal fun Modifier.detailListSegment(index: Int, count: Int, verticalPadding: Dp = 0.dp): Modifier =
    padding(
        start = 16.dp,
        end = 16.dp,
        top = if (index == 0) verticalPadding else 2.dp,
        bottom = if (index == count - 1) verticalPadding else 0.dp,
    ).clip(segmentedListShape(first = index == 0, last = index == count - 1))

@Composable
internal fun ArtistRating(id: Long, showEmpty: Boolean = false) {
    val app = LocalApp.current
    val rating = (app.state.profile.ratings[id.toString()] ?: 0).coerceIn(-1, 3)
    val description =
        when {
            rating > 0 -> stringResource(R.string.rating_value, rating)
            rating < 0 ->
                stringResource(
                    alternativeRatings
                        .firstOrNull { it.first == app.state.profile.icons[id.toString()] }
                        ?.second ?: R.string.not_interested
                )
            else -> stringResource(R.string.rating_action)
        }
    Row(
        Modifier.semantics { contentDescription = description },
        horizontalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        if (rating > 0 && !app.state.settings.flames)
            RatingHeartIcon(rating, Modifier.size(22.dp), tint = MaterialTheme.colorScheme.primary)
        else if (rating > 0)
            repeat(rating) {
                Icon(
                    Icons.Default.LocalFireDepartment,
                    null,
                    Modifier.size(16.dp),
                    tint = MaterialTheme.colorScheme.primary,
                )
            }
        else if (rating < 0)
            Icon(negativeSymbol(app.state.profile.icons[id.toString()]), null, Modifier.size(20.dp))
        else if (showEmpty)
            Icon(
                Icons.Default.FavoriteBorder,
                null,
                Modifier.size(20.dp),
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
            )
    }
}

internal fun stageSymbol(place: ProgramPlace): ImageVector =
    when {
        place.placeKey.startsWith("t:parking") || place.mapGrouping?.categoryID == "parking" ->
            Icons.Default.LocalParking
        place.mapGrouping?.categoryID == "food" -> Icons.Default.Restaurant
        place.mapGrouping?.categoryID == "entrance" -> Icons.AutoMirrored.Filled.Login
        place.mapGrouping?.categoryID == "toilets" -> Icons.Default.Wc
        place.mapGrouping?.categoryID == "firstAid" -> Icons.Default.MedicalServices
        place.typeCode in 1..3 || place.stageCode != null -> Icons.Default.MusicNote
        else -> Icons.Default.Info
    }

@Composable
internal fun stageContainer(place: ProgramPlace) =
    when (place.typeCode) {
        1 -> MaterialTheme.colorScheme.primaryContainer
        2 -> MaterialTheme.colorScheme.secondaryContainer
        3 -> MaterialTheme.colorScheme.tertiaryContainer
        else -> MaterialTheme.colorScheme.surfaceContainerHighest
    }

@Composable
internal fun StageBadge(place: ProgramPlace, size: Dp = 36.dp) {
    val title = place.names.text(language)
    Surface(
        Modifier.size(size).semantics { contentDescription = title },
        shape = MaterialTheme.shapes.small,
        color = stageContainer(place),
    ) {
        Box(contentAlignment = Alignment.Center) {
            if (!place.stageCode.isNullOrBlank())
                Text(
                    place.stageCode.orEmpty(),
                    style = MaterialTheme.typography.labelLarge,
                    // This is an icon glyph; the adjacent place name scales with the system font.
                    fontSize = (size.value * .45f / LocalDensity.current.fontScale).sp,
                    lineHeight = (size.value * .6f / LocalDensity.current.fontScale).sp,
                    maxLines = 1,
                )
            else Icon(stageSymbol(place), null, Modifier.size(size * .55f))
        }
    }
}

@Composable
internal fun EventRow(
    event: ProgramOccurrence,
    showDate: Boolean = false,
    warning: String? = null,
    highlighted: Boolean = false,
    showArtist: Boolean = true,
    showStage: Boolean = true,
    modifier: Modifier = Modifier,
    containerColor: Color = MaterialTheme.colorScheme.surface,
    onClick: (() -> Unit)? = null,
) {
    val app = LocalApp.current
    var menu by remember(event.eventID) { mutableStateOf(false) }
    var rate by remember(event.eventID) { mutableStateOf(false) }
    val saved = event.eventID in app.state.profile.saved
    val saveLabel = stringResource(if (saved) R.string.unsave_event else R.string.save_event)
    val rateLabel = stringResource(R.string.rating_action)
    val isStageProgram = showArtist && !showStage
    val hasArtistRating =
        showArtist &&
            (app.state.profile.ratings[event.artist.artistID.toString()] ?: 0).coerceIn(-1, 3) != 0
    val showsSelectionLabel = highlighted && !isStageProgram
    val hasSupportingContent =
        hasArtistRating ||
            (showArtist && showStage) ||
            showDate ||
            showsSelectionLabel ||
            warning != null
    val background =
        if (highlighted) MaterialTheme.colorScheme.secondaryContainer
        else containerColor
    Box {
        ListItem(
            colors = ListItemDefaults.colors(containerColor = background),
            modifier =
                modifier.combinedClickable(
                        onClick = { onClick?.invoke() ?: app.event(event.eventID) },
                        onLongClickLabel = stringResource(R.string.concert_actions),
                        onLongClick = { menu = true },
                    )
                    .semantics {
                        selected = highlighted
                        customActions = buildList {
                            if (app.state.edition.editable) {
                                add(
                                    CustomAccessibilityAction(saveLabel) {
                                        app.model.saveEvent(event.eventID)
                                        true
                                    }
                                )
                                if (event.artist.isMetadataAvailable)
                                    add(
                                        CustomAccessibilityAction(rateLabel) {
                                            rate = true
                                            true
                                        }
                                    )
                            }
                        }
                    },
            headlineContent = {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    if (!showArtist) StageBadge(event.stage, 24.dp)
                    Text(
                        if (showArtist) event.artist.name else event.stage.names.text(language),
                        style = MaterialTheme.typography.titleSmall,
                    )
                }
            },
            overlineContent =
                if (showArtist)
                    ({
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(
                                event.startTimestamp?.let { dateTime(it, "HH:mm", event.zoneID) }
                                    ?: "—",
                                fontFamily = androidx.compose.ui.text.font.FontFamily.Monospace,
                            )
                            event.tags
                                .firstOrNull { it.showsOnTimeline }
                                ?.let {
                                    Text(
                                        it.titles.text(language),
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                }
                        }
                    })
                else null,
            supportingContent =
                if (hasSupportingContent)
                    ({
                        Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                            if (hasArtistRating) ArtistRating(event.artist.artistID)
                            if (showArtist && showStage)
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                ) {
                                    StageBadge(event.stage, 22.dp)
                                    Text(
                                        event.stage.names.text(language),
                                        style = MaterialTheme.typography.bodyMedium,
                                    )
                                }
                            if (showDate)
                                Text(
                                    eventDate(event) +
                                        (event.confirmedDuration?.let {
                                            " · " +
                                                stringResource(
                                                    R.string.duration,
                                                    it.minutes,
                                                )
                                        } ?: ""),
                                    style = MaterialTheme.typography.bodySmall,
                                )
                            if (showsSelectionLabel)
                                Text(
                                    stringResource(R.string.selected_concert),
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSecondaryContainer,
                                )
                            if (warning != null)
                                Text(
                                    warning,
                                    color = MaterialTheme.colorScheme.error,
                                    style = MaterialTheme.typography.bodySmall,
                                )
                        }
                    })
                else null,
            leadingContent = {
                if (showArtist)
                    ArtistPhoto(
                        event.artist,
                        Modifier.size(if (isStageProgram) 48.dp else 56.dp)
                            .clip(MaterialTheme.shapes.medium),
                        description = null,
                    )
                else
                    Text(
                        event.startTimestamp?.let { dateTime(it, "HH:mm", event.zoneID) } ?: "—",
                        style = MaterialTheme.typography.titleSmall,
                    )
            },
            trailingContent = {
                if (app.state.edition.editable)
                    IconToggleButton(saved, { app.model.saveEvent(event.eventID) }) {
                        Icon(
                            if (saved) Icons.Default.Bookmark else Icons.Default.BookmarkBorder,
                            stringResource(
                                if (saved) R.string.unsave_event else R.string.save_event
                            ),
                            tint =
                                if (saved) MaterialTheme.colorScheme.primary
                                else MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
            },
        )
        ConcertActions(event, menu, { menu = false }, { rate = true })
    }
    if (rate) RatingSheet(event.artist) { rate = false }
}
