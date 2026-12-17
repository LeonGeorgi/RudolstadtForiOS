@file:OptIn(androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*
import kotlin.math.roundToInt

@Composable
internal fun PlaceRow(place: ProgramPlace, onClick: (() -> Unit)? = null) {
    val app = LocalApp.current
    ListItem(
        headlineContent = { Text(place.names.text(language)) },
        supportingContent = { place.area?.let { Text(it.names.text(language)) } },
        leadingContent = { StageBadge(place) },
        modifier = Modifier.clickable { onClick?.invoke() ?: app.place(place.placeKey) },
    )
}

@Composable
internal fun PlaceMapPreview(place: ProgramPlace, modifier: Modifier = Modifier) {
    val app = LocalApp.current
    val context = LocalContext.current
    Box(modifier.fillMaxWidth().height(210.dp).clip(MaterialTheme.shapes.large)) {
        val plan = app.content.program.sitePlan
        if (plan?.background != null)
            SitePlanView(plan, listOf(place), place.placeKey, preview = true)
        else
            FestivalMap(
                listOf(place),
                place.placeKey,
                Modifier.fillMaxSize(),
                preview = true,
            )
        if (place.hasUsableLocation)
            FilledTonalIconButton(
                onClick = {
                    openURL(
                        context,
                        "geo:0,0?q=${place.latitude},${place.longitude}(${android.net.Uri.encode(place.names.text(app.language))})",
                    )
                },
                Modifier.align(Alignment.TopEnd).padding(8.dp),
            ) {
                Icon(
                    Icons.AutoMirrored.Filled.OpenInNew,
                    stringResource(R.string.open_in_maps_app),
                )
            }
        FilledTonalIconButton(
            onClick = { app.showPlaceOnMap(place.placeKey) },
            Modifier.align(Alignment.BottomEnd).padding(8.dp),
        ) {
            Icon(Icons.Default.OpenInFull, stringResource(R.string.open_map))
        }
    }
}

@Composable
internal fun PlaceScreen(id: String?, highlightedEvent: Long? = null) {
    val app = LocalApp.current
    val place = app.content.places[id]
    if (place == null) {
        Page(stringResource(R.string.stage)) { Status(stringResource(R.string.not_found)) }
        return
    }
    Page(place.names.text(language)) { modifier -> PlaceContent(place, modifier, highlightedEvent) }
}

@Composable
private fun PlaceContent(
    place: ProgramPlace,
    modifier: Modifier = Modifier,
    highlightedEvent: Long? = null,
    showMap: Boolean = true,
    onSelectPlace: ((String) -> Unit)? = null,
) {
    val app = LocalApp.current
    val context = LocalContext.current
    val days = app.content.details.placeDays(place.placeKey)
    var day by
        rememberSaveable(place.placeKey, highlightedEvent) {
            mutableStateOf(
                app.content.details.initialPlaceDay(
                    place.placeKey,
                    highlightedEvent,
                    app.content.days,
                    now(),
                )
            )
        }
    val nearby = app.content.details.nearby(place.placeKey)
    val programItems: LazyListScope.() -> Unit = {
        if (days.isNotEmpty()) {
            val events = days.firstOrNull { it.dayID == day }?.events.orEmpty()
            item {
                PlaceProgramDays(
                    app.content.days.filter { d -> days.any { it.dayID == d.id } },
                    day,
                ) {
                    day = it
                }
            }
            itemsIndexed(events, key = { _, event -> event.eventID }) { index, event ->
                EventRow(
                    event,
                    highlighted = event.eventID == highlightedEvent,
                    showStage = false,
                    modifier = Modifier.detailListSegment(index, events.size, 8.dp),
                    containerColor = MaterialTheme.colorScheme.surfaceContainer,
                )
            }
        }
    }

    LazyColumn(modifier, contentPadding = PaddingValues(bottom = 24.dp)) {
        if (showMap)
            item {
                ListItem(
                    headlineContent = {
                        Text(
                            place.names.text(language),
                            style = MaterialTheme.typography.titleLarge,
                        )
                    },
                    supportingContent = { Text(place.detailSubtitle(language)) },
                    leadingContent = { StageBadge(place, 48.dp) },
                )
            }
        if (!showMap) programItems()
        if (showMap && (place.hasUsableLocation || app.content.program.sitePlan != null))
            item {
                PlaceMapPreview(place, Modifier.padding(horizontal = 16.dp))
            }
        item { Body(place.descriptions) }
        if (place.locationIsApproximate)
            item {
                Text(
                    stringResource(R.string.approximate),
                    Modifier.padding(16.dp),
                    style = MaterialTheme.typography.bodySmall,
                )
            }
        items(app.content.prepared.locations.links[place.placeKey].orEmpty()) { WebLink(it) }
        if (showMap) programItems()
        if (nearby.isNotEmpty()) {
            item { Heading(stringResource(R.string.nearby)) }
            items(nearby) { near ->
                ListItem(
                    headlineContent = { Text(near.place.names.text(language)) },
                    supportingContent = {
                        Text(
                            stringResource(
                                R.string.walking,
                                near.transfer.walkingMinutes,
                                near.transfer.distanceInMeters.roundToInt(),
                            )
                        )
                    },
                    leadingContent = { StageBadge(near.place) },
                    modifier =
                        Modifier.clickable {
                            onSelectPlace?.invoke(near.place.placeKey)
                                ?: app.place(near.place.placeKey)
                        },
                )
            }
        }
    }
}

@Composable
private fun PlaceProgramDays(days: List<ProgramDay>, selected: String, onSelect: (String) -> Unit) {
    if (days.isEmpty()) return
    val colors = MaterialTheme.colorScheme
    val density = LocalDensity.current
    val minimumDayWidth = 64.dp * density.fontScale.coerceAtLeast(1f)
    val gap = ButtonGroupDefaults.ConnectedSpaceBetween
    val scroll = rememberScrollState()
    BoxWithConstraints(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp)) {
        val width = maxOf(maxWidth, minimumDayWidth * days.size + gap * (days.size - 1))
        val selectedIndex = days.indexOfFirst { it.id == selected }
        LaunchedEffect(width, maxWidth, selectedIndex, density) {
            if (width > maxWidth && selectedIndex >= 0) {
                val offset =
                    (minimumDayWidth + gap) * selectedIndex + (minimumDayWidth - maxWidth) / 2
                scroll.scrollTo(with(density) { offset.roundToPx() }.coerceAtLeast(0))
            }
        }
        Row(
            Modifier.horizontalScroll(scroll).width(width).selectableGroup(),
            horizontalArrangement = Arrangement.spacedBy(gap),
        ) {
            days.forEachIndexed { index, day ->
                ToggleButton(
                    checked = day.id == selected,
                    onCheckedChange = { onSelect(day.id) },
                    modifier =
                        Modifier.weight(1f).semantics {
                            role = Role.RadioButton
                            this.selected = day.id == selected
                        },
                    shapes =
                        when {
                            days.size == 1 -> ToggleButtonDefaults.shapes()
                            index == 0 -> ButtonGroupDefaults.connectedLeadingButtonShapes()
                            index == days.lastIndex ->
                                ButtonGroupDefaults.connectedTrailingButtonShapes()
                            else -> ButtonGroupDefaults.connectedMiddleButtonShapes()
                        },
                    colors =
                        ToggleButtonDefaults.toggleButtonColors(
                            containerColor = colors.surfaceContainerHigh,
                            contentColor = colors.onSurfaceVariant,
                            checkedContainerColor = colors.primary,
                            checkedContentColor = colors.onPrimary,
                        ),
                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 8.dp),
                ) {
                    Text(dateTime(day.start, "EEE d"))
                }
            }
        }
    }
}

@Composable
internal fun MapPlacePanel(
    places: List<ProgramPlace>,
    selected: String?,
    clear: () -> Unit,
    select: (String) -> Unit,
) {
    val app = LocalApp.current
    val place = app.content.places[selected]
    Column(Modifier.fillMaxWidth()) {
        if (place == null)
            Text(
                stringResource(R.string.places),
                Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                style = MaterialTheme.typography.titleMedium,
            )
        else
            ListItem(
                colors =
                    ListItemDefaults.colors(
                        containerColor = MaterialTheme.colorScheme.surfaceContainerLow
                    ),
                headlineContent = {
                    Text(
                        place.names.text(app.language),
                        style = MaterialTheme.typography.titleMedium,
                    )
                },
                supportingContent = { Text(place.detailSubtitle(app.language)) },
                leadingContent = { StageBadge(place) },
                trailingContent = {
                    IconButton(onClick = clear) {
                        Icon(Icons.Default.Close, stringResource(R.string.back_to_places))
                    }
                },
            )
        if (place == null)
            LazyColumn(Modifier.fillMaxWidth()) {
                if (places.isEmpty())
                    item { Text(stringResource(R.string.empty), Modifier.padding(16.dp)) }
                items(places, key = { it.placeKey }) { item ->
                    PlaceRow(item) { select(item.placeKey) }
                }
            }
        else
            key(place.placeKey) {
                PlaceContent(
                    place,
                    Modifier.fillMaxWidth(),
                    showMap = false,
                    onSelectPlace = select,
                )
            }
    }
}

private fun ProgramPlace.detailSubtitle(language: String): String =
    listOfNotNull(area?.names?.text(language), admission?.titles?.text(language))
        .filter { it.isNotBlank() }
        .joinToString(" · ")
