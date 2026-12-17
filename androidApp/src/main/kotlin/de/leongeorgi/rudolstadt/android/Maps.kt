@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
    androidx.compose.ui.ExperimentalComposeUiApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*

@Composable
internal fun MapScreen(selected: String = "", back: Boolean = false) {
    val app = LocalApp.current
    var list by rememberSaveable { mutableStateOf(false) }
    var searchVisible by rememberSaveable { mutableStateOf(false) }
    var filters by rememberSaveable { mutableStateOf(false) }
    var offlineMap by rememberSaveable { mutableStateOf(false) }
    var selection by
        rememberSaveable(selected) { mutableStateOf(selected.takeIf { it.isNotEmpty() }) }
    var query by rememberSaveable { mutableStateOf("") }
    var area by rememberSaveable { mutableStateOf<Long?>(null) }
    var admission by rememberSaveable { mutableStateOf<String?>(null) }
    var category by rememberSaveable {
        mutableStateOf(if (app.content.program.sitePlan != null) "stage" else null)
    }
    LaunchedEffect(selected) {
        if (selected.isNotEmpty()) {
            category = app.content.prepared.locations.mapAssignments[selected]
            area = null
            admission = null
        }
    }
    val places =
        app.content.program.places.filter { place ->
            place.isMetadataAvailable &&
                de.leongeorgi.rudolstadt.discovery.TextSearch.any(
                    listOf(
                            place.names.text(app.language),
                            place.area?.names?.text(app.language).orEmpty(),
                            place.stageCode.orEmpty(),
                            place.descriptions?.texts?.text(app.language).orEmpty(),
                        )
                        .map(::foldText),
                    foldText(query),
                ) &&
                (area == null || place.area?.areaID == area) &&
                (admission == null || admission == place.admission?.categoryID) &&
                (category == null ||
                    app.content.prepared.locations.mapAssignments[place.placeKey] == category)
        }
    val activeFilters = area != null || admission != null || category != null
    LaunchedEffect(places.map { it.placeKey }) {
        if (selection != null && places.none { it.placeKey == selection }) selection = null
    }
    BackHandler(enabled = selection != null && !back) { selection = null }
    Page(
        if (app.content.program.sitePlan != null) stringResource(R.string.site_plan)
        else stringResource(R.string.map_title),
        back = back,
        actions = {
            if (app.state.edition.definition.identity.festivalID == "rudolstadt")
                IconButton(onClick = { offlineMap = true }) {
                    Icon(Icons.Default.DownloadForOffline, stringResource(R.string.offline_map))
                }
            IconButton(onClick = { searchVisible = !searchVisible }) {
                Icon(Icons.Default.Search, stringResource(R.string.search_places))
            }
            IconButton(onClick = { filters = true }) {
                BadgedBox(badge = { if (activeFilters) Badge() }) {
                    Icon(Icons.Default.Tune, stringResource(R.string.filters))
                }
            }
            IconButton(onClick = { list = !list }) {
                Icon(
                    if (list) Icons.Default.Map else Icons.AutoMirrored.Filled.ViewList,
                    stringResource(if (list) R.string.map_title else R.string.list_view),
                )
            }
        },
    ) { modifier ->
        Column(modifier) {
            SourceNotice()
            AnimatedVisibility(searchVisible || query.isNotEmpty()) {
                TextField(
                    value = query,
                    onValueChange = { query = it },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp),
                    shape = MaterialTheme.shapes.extraLarge,
                    colors =
                        TextFieldDefaults.colors(
                            focusedIndicatorColor = Color.Transparent,
                            unfocusedIndicatorColor = Color.Transparent,
                        ),
                    placeholder = { Text(stringResource(R.string.search_places)) },
                    leadingIcon = { Icon(Icons.Default.Search, null) },
                    trailingIcon = {
                        if (query.isNotEmpty())
                            IconButton(onClick = { query = "" }) {
                                Icon(Icons.Default.Clear, stringResource(R.string.clear))
                            }
                    },
                )
            }
            if (list) LazyColumn { items(places, key = { it.placeKey }) { PlaceRow(it) } }
            else
                BoxWithConstraints(Modifier.weight(1f)) {
                    val panelHeight = maxHeight * .9f
                    val wide = maxWidth >= 840.dp || (maxWidth >= 700.dp && maxHeight < 480.dp)
                    val select: (String) -> Unit = { selection = it }
                    val map: @Composable () -> Unit = {
                        val plan = app.content.program.sitePlan
                        if (plan?.background != null)
                            SitePlanView(plan, places, selection.orEmpty(), onSelectPlace = select)
                        else
                            FestivalMap(
                                places,
                                selection.orEmpty(),
                                Modifier.fillMaxSize(),
                                onSelectPlace = select,
                            )
                    }
                    val detail: @Composable () -> Unit = {
                        MapPlacePanel(places, selection, { selection = null }, select)
                    }
                    if (wide)
                        Row(Modifier.fillMaxSize()) {
                            Box(Modifier.weight(1f)) { map() }
                            Surface(
                                Modifier.width(360.dp).fillMaxHeight(),
                                color = MaterialTheme.colorScheme.surfaceContainerLow,
                            ) {
                                detail()
                            }
                        }
                    else {
                        val sheetState = rememberBottomSheetScaffoldState()
                        BottomSheetScaffold(
                            scaffoldState = sheetState,
                            sheetPeekHeight =
                                if (selection == null) 160.dp
                                else (maxHeight * .42f).coerceIn(96.dp, 260.dp),
                            sheetContainerColor = MaterialTheme.colorScheme.surfaceContainerLow,
                            sheetContent = {
                                Box(Modifier.fillMaxWidth().heightIn(max = panelHeight)) {
                                    detail()
                                }
                            },
                        ) { padding ->
                            // Leave the visible sheet area clear for map attribution and controls.
                            Box(
                                Modifier.fillMaxSize()
                                    .padding(bottom = padding.calculateBottomPadding())
                            ) {
                                map()
                            }
                        }
                    }
                }
        }
    }
    if (offlineMap) OfflineCityMapSheet(onDismiss = { offlineMap = false })
    if (filters)
        ModalBottomSheet(onDismissRequest = { filters = false }) {
            Column(Modifier.fillMaxWidth().padding(bottom = 24.dp)) {
                Heading(stringResource(R.string.filters))
                FlowRow(
                    Modifier.padding(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    ChoiceChip(
                        stringResource(R.string.area),
                        area?.toString(),
                        app.content.program.areas.map {
                            it.areaID.toString() to it.names.text(language)
                        },
                    ) {
                        area = it?.toLongOrNull()
                    }
                    if (app.content.prepared.locations.admission.isNotEmpty())
                        ChoiceChip(
                            stringResource(R.string.admission),
                            admission,
                            app.content.prepared.locations.admission.map {
                                it.categoryID to it.titles.text(language)
                            },
                        ) {
                            admission = it
                        }
                    ChoiceChip(
                        stringResource(R.string.places),
                        category,
                        app.content.prepared.locations.mapCategories.map {
                            it.categoryID to it.titles.text(language)
                        },
                    ) {
                        category = it
                    }
                }
                TextButton(
                    onClick = {
                        area = null
                        admission = null
                        category = null
                        query = ""
                    },
                    modifier = Modifier.padding(horizontal = 16.dp),
                ) {
                    Text(stringResource(R.string.reset_filters))
                }
            }
        }
}

@Composable
internal fun ChoiceChip(
    label: String,
    value: String?,
    values: List<Pair<String, String>>,
    changed: (String?) -> Unit,
) {
    if (values.isEmpty()) return
    var expanded by remember { mutableStateOf(false) }
    Box {
        FilterChip(
            value != null,
            { expanded = true },
            { Text(values.firstOrNull { it.first == value }?.second ?: label) },
            trailingIcon = { Icon(Icons.Default.ArrowDropDown, null) },
        )
        DropdownMenu(expanded, { expanded = false }) {
            DropdownMenuItem(
                text = { Text(stringResource(R.string.all)) },
                onClick = {
                    changed(null)
                    expanded = false
                },
            )
            values.forEach { (key, text) ->
                DropdownMenuItem(
                    text = { Text(text) },
                    onClick = {
                        changed(key)
                        expanded = false
                    },
                )
            }
        }
    }
}
