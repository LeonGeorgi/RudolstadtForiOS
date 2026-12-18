@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.text.input.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.text
import de.leongeorgi.rudolstadt.android.data.year
import de.leongeorgi.rudolstadt.discovery.ArtistPublicLink
import de.leongeorgi.rudolstadt.festival.ProgramArtist
import de.leongeorgi.rudolstadt.festival.ProgramOccurrence
import de.leongeorgi.rudolstadt.profile.ProfileMutation

internal val alternativeRatings =
    listOf(
        "hand.thumbsdown.fill" to R.string.not_interested,
        "questionmark.circle.fill" to R.string.rating_undecided,
        "exclamationmark.triangle.fill" to R.string.rating_unsuitable,
        "clock.arrow.trianglehead.counterclockwise.rotate.90" to R.string.rating_revisit,
        "zzz" to R.string.rating_not_for_me,
        "moon.zzz.fill" to R.string.rating_late,
    )

@Composable
internal fun RatingSheet(artist: ProgramArtist, dismiss: () -> Unit) {
    val app = LocalApp.current
    val rating = app.state.profile.ratings[artist.artistID] ?: 0
    val icon = app.state.profile.icons[artist.artistID.toString()] ?: "hand.thumbsdown.fill"
    ModalBottomSheet(onDismissRequest = dismiss) {
        LazyColumn(contentPadding = PaddingValues(bottom = 24.dp)) {
            item {
                Text(
                    artist.name,
                    Modifier.padding(horizontal = 24.dp),
                    style = MaterialTheme.typography.headlineSmall,
                )
            }
            item {
                Text(
                    stringResource(R.string.rating_prompt),
                    Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            items(3) { index ->
                val value = index + 1
                ListItem(
                    headlineContent = {
                        Text(
                            stringResource(
                                listOf(
                                    R.string.rating_interest_1,
                                    R.string.rating_interest_2,
                                    R.string.rating_interest_3,
                                )[index]
                            )
                        )
                    },
                    leadingContent = {
                        Row(
                            Modifier.width(76.dp),
                            horizontalArrangement = Arrangement.spacedBy(3.dp),
                        ) {
                            if (app.state.settings.flames)
                                repeat(value) {
                                    Icon(
                                        Icons.Default.LocalFireDepartment,
                                        null,
                                        Modifier.size(22.dp),
                                        tint = MaterialTheme.colorScheme.primary,
                                    )
                                }
                            else
                                RatingHeartIcon(
                                    value,
                                    Modifier.size(28.dp),
                                    tint = MaterialTheme.colorScheme.primary,
                                )
                        }
                    },
                    trailingContent = { RadioButton(rating == value, null) },
                    modifier =
                        Modifier.clickable {
                            app.model.rate(artist.artistID, value)
                            dismiss()
                        },
                )
            }
            item {
                HorizontalDivider(Modifier.padding(horizontal = 24.dp))
                Heading(stringResource(R.string.rating_other))
            }
            items(alternativeRatings.size) { index ->
                val (symbol, title) = alternativeRatings[index]
                ListItem(
                    headlineContent = { Text(stringResource(title)) },
                    leadingContent = { Icon(negativeSymbol(symbol), null) },
                    trailingContent = { RadioButton(rating < 0 && icon == symbol, null) },
                    modifier =
                        Modifier.clickable {
                            app.model.mutate(
                                ProfileMutation.SetArtistIcon(artist.artistID, iconName = symbol)
                            )
                            dismiss()
                        },
                )
            }
            item {
                TextButton(
                    onClick = {
                        app.model.rate(artist.artistID, 0)
                        dismiss()
                    },
                    Modifier.padding(horizontal = 16.dp),
                ) {
                    Icon(Icons.Default.Clear, null)
                    Spacer(Modifier.width(8.dp))
                    Text(stringResource(R.string.remove_rating))
                }
            }
        }
    }
}

@Composable
internal fun NoteEditor(artist: ProgramArtist, dismiss: () -> Unit) {
    val app = LocalApp.current
    val original =
        remember(artist.artistID) { app.state.profile.notes[artist.artistID.toString()].orEmpty() }
    val note = rememberTextFieldState(original)
    var confirmDiscard by rememberSaveable { mutableStateOf(false) }
    fun requestDismiss() {
        if (note.text.toString().trim() != original.trim()) confirmDiscard = true else dismiss()
    }
    AlertDialog(
        onDismissRequest = ::requestDismiss,
        title = { Text(stringResource(R.string.notes)) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(artist.name, style = MaterialTheme.typography.bodyMedium)
                OutlinedTextField(
                    state = note,
                    modifier = Modifier.fillMaxWidth(),
                    lineLimits = TextFieldLineLimits.MultiLine(4, 10),
                    placeholder = { Text(stringResource(R.string.note_placeholder)) },
                )
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    app.model.note(artist.artistID, note.text.toString())
                    dismiss()
                }
            ) {
                Text(stringResource(R.string.save))
            }
        },
        dismissButton = {
            TextButton(onClick = ::requestDismiss) { Text(stringResource(R.string.cancel)) }
        },
    )
    if (confirmDiscard)
        ConfirmationDialog(
            R.string.discard_title,
            R.string.discard_message,
            action = R.string.discard,
            cancel = R.string.keep_editing,
            onDismiss = { confirmDiscard = false },
            onConfirm = dismiss,
        )
}

internal enum class BookmarkPlacement {
    PROGRAM,
    ARTIST,
    FRIEND,
    TOOLBAR,
}

@Composable
internal fun ConcertBookmark(
    eventID: Long,
    placement: BookmarkPlacement,
    modifier: Modifier = Modifier,
) {
    val app = LocalApp.current
    val saved = eventID in app.state.profile.saved
    val icon = if (saved) Icons.Default.Bookmark else Icons.Default.BookmarkBorder
    val label = stringResource(if (saved) R.string.unsave_event else R.string.save_event)
    if (app.state.edition.editable) {
        IconToggleButton(saved, { app.model.saveEvent(eventID) }, modifier) {
            val tint =
                when {
                    placement == BookmarkPlacement.TOOLBAR -> LocalContentColor.current
                    saved -> MaterialTheme.colorScheme.primary
                    else -> MaterialTheme.colorScheme.onSurfaceVariant
                }
            Icon(icon, label, tint = tint)
        }
    } else {
        when (placement) {
            BookmarkPlacement.PROGRAM -> Unit
            BookmarkPlacement.ARTIST ->
                if (saved) Icon(icon, label, tint = MaterialTheme.colorScheme.primary)
            BookmarkPlacement.FRIEND -> Icon(icon, label)
            BookmarkPlacement.TOOLBAR -> if (saved) Icon(icon, stringResource(R.string.saved))
        }
    }
}

private enum class ConcertSheet {
    ACTIONS,
    RATING,
}

@Composable
internal fun ConcertActionBox(
    event: ProgramOccurrence,
    modifier: Modifier = Modifier,
    highlighted: Boolean? = null,
    fromArtist: Boolean = false,
    onClick: (() -> Unit)? = null,
    content: @Composable (Modifier) -> Unit,
) {
    val app = LocalApp.current
    var sheet by
        if (fromArtist) rememberSaveable(event.eventID) { mutableStateOf<ConcertSheet?>(null) }
        else remember(event.eventID) { mutableStateOf<ConcertSheet?>(null) }
    val saved = event.eventID in app.state.profile.saved
    val saveLabel = stringResource(if (saved) R.string.unsave_event else R.string.save_event)
    val rateLabel = stringResource(R.string.rating_action)
    val actions =
        Modifier.combinedClickable(
                onClick = onClick ?: { app.event(event.eventID, fromArtist) },
                onLongClickLabel = stringResource(R.string.concert_actions),
                onLongClick = { sheet = ConcertSheet.ACTIONS },
            )
            .semantics(mergeDescendants = fromArtist) {
                if (highlighted != null) selected = highlighted
                if (fromArtist && !app.state.edition.editable) return@semantics
                customActions = buildList {
                    if (!app.state.edition.editable) return@buildList
                    add(
                        CustomAccessibilityAction(saveLabel) {
                            app.model.saveEvent(event.eventID)
                            true
                        }
                    )
                    if (!fromArtist && event.artist.isMetadataAvailable)
                        add(
                            CustomAccessibilityAction(rateLabel) {
                                sheet = ConcertSheet.RATING
                                true
                            }
                        )
                }
            }
    Box(modifier) { content(actions) }
    when (sheet) {
        ConcertSheet.ACTIONS ->
            ConcertActions(event, { sheet = null }, { sheet = ConcertSheet.RATING })
        ConcertSheet.RATING -> RatingSheet(event.artist) { sheet = null }
        null -> Unit
    }
}

@Composable
private fun ConcertActions(
    event: ProgramOccurrence,
    dismiss: () -> Unit,
    rate: () -> Unit,
) {
    val app = LocalApp.current
    val context = LocalContext.current
    val saved = event.eventID in app.state.profile.saved
    ModalBottomSheet(
        onDismissRequest = dismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        LazyColumn(contentPadding = PaddingValues(bottom = 24.dp)) {
            item {
                ListItem(
                    headlineContent = {
                        Text(event.artist.name, style = MaterialTheme.typography.titleLarge)
                    },
                    supportingContent = {
                        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text(
                                eventDate(event) +
                                    " · " +
                                    (event.startTimestamp?.let {
                                        dateTime(it, "HH:mm", event.zoneID)
                                    } ?: stringResource(R.string.unknown_time))
                            )
                            Text(event.stage.names.text(app.language))
                            ArtistRating(event.artist.artistID)
                        }
                    },
                    leadingContent = {
                        ArtistPhoto(
                            event.artist,
                            Modifier.size(72.dp).clip(MaterialTheme.shapes.large),
                        )
                    },
                )
            }
            if (app.state.settings.summaries)
                event.artist.summaries
                    .firstOrNull { it.language == app.language }
                    ?.let { summary ->
                        item {
                            Text(
                                summary.text,
                                Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
                                style = MaterialTheme.typography.bodyMedium,
                                maxLines = 4,
                                overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis,
                            )
                        }
                    }
            actionRow(R.string.concert_details, Icons.Default.Info) {
                dismiss()
                app.event(event.eventID)
            }
            if (app.state.edition.isRudolstadt) {
                actionRow(R.string.share_concert, Icons.Default.Share) {
                    val link =
                        ArtistPublicLink(
                            app.state.edition.year,
                            event.artist.artistID,
                            event.eventID,
                        )
                    link.url()?.let { url ->
                        dismiss()
                        share(context, "${event.artist.name}\n$url")
                    }
                }
            }
            actionRow(R.string.open_stage, Icons.Default.Place) {
                dismiss()
                app.place(event.stage.placeKey, event.eventID)
            }
            if (app.state.edition.editable) {
                actionRow(
                    if (saved) R.string.unsave_event else R.string.save_event,
                    if (saved) Icons.Default.BookmarkRemove else Icons.Default.BookmarkAdd,
                ) {
                    app.model.saveEvent(event.eventID)
                    dismiss()
                }
                if (event.artist.isMetadataAvailable)
                    actionRow(R.string.rating_action, Icons.Default.FavoriteBorder) {
                        dismiss()
                        rate()
                    }
            }
        }
    }
}

private fun LazyListScope.actionRow(
    title: Int,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    onClick: () -> Unit,
) {
    item {
        ListItem(
            headlineContent = { Text(stringResource(title)) },
            leadingContent = { Icon(icon, null) },
            modifier = Modifier.clickable(onClick = onClick),
        )
    }
}
