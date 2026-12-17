@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.CountryParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.maplibre.geojson.FeatureCollection

@Composable
internal fun WorldScreen() {
    val app = LocalApp.current
    val counts =
        remember(app.content) {
            app.content.program.artists
                .filter { !it.hiddenFromArtistList }
                .flatMap { a ->
                    a.content.countryCodes.mapNotNull(CountryParser::alpha2).distinct()
                }
                .groupingBy { it }
                .eachCount()
        }
    val data by
        produceState<FeatureCollection?>(null, counts) {
            value =
                withContext(Dispatchers.Default) {
                    FeatureCollection.fromJson(resourceText("world_countries.geojson")).also {
                        collection ->
                        collection.features()?.forEach { feature ->
                            val code =
                                listOf("ISO_A2", "ISO_A2_EH", "POSTAL")
                                    .mapNotNull { key ->
                                        feature.getStringProperty(key)?.takeIf {
                                            it.length == 2 && it != "-99"
                                        }
                                    }
                                    .firstOrNull()
                                    .orEmpty()
                            feature.addStringProperty("country", code)
                            feature.addNumberProperty("count", counts[code] ?: 0)
                        }
                    }
                }
        }
    val countries = counts.keys.sortedBy { countryName(it, app.language) }
    var selectedCountry by rememberSaveable { mutableStateOf<String?>(null) }
    val artists =
        remember(app.content, selectedCountry) {
            app.content.program.artists
                .filter { artist ->
                    !artist.hiddenFromArtistList &&
                        artist.content.countryCodes.any {
                            CountryParser.alpha2(it) == selectedCountry
                        }
                }
                .sortedBy { foldText(it.name) }
        }
    BackHandler(enabled = selectedCountry != null) { selectedCountry = null }
    Page(stringResource(R.string.world_title)) { modifier ->
        BoxWithConstraints(modifier) {
            val wide = maxWidth >= 840.dp || (maxWidth >= 700.dp && maxHeight < 480.dp)
            val panelHeight = maxHeight * .9f
            val detail: @Composable () -> Unit = {
                Column(Modifier.fillMaxWidth()) {
                    Row(
                        Modifier.fillMaxWidth().padding(start = 24.dp, end = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(Modifier.weight(1f).padding(vertical = 8.dp)) {
                            Text(
                                selectedCountry?.let {
                                    "${CountryParser.flag(it).orEmpty()} ${countryName(it, app.language)}"
                                } ?: stringResource(R.string.countries),
                                style = MaterialTheme.typography.titleLarge,
                            )
                            if (selectedCountry != null)
                                Text(
                                    androidx.compose.ui.res.pluralStringResource(
                                        R.plurals.artist_count,
                                        artists.size,
                                        artists.size,
                                    ),
                                    style = MaterialTheme.typography.bodySmall,
                                )
                        }
                        if (selectedCountry != null)
                            IconButton(onClick = { selectedCountry = null }) {
                                Icon(
                                    Icons.AutoMirrored.Filled.ArrowBack,
                                    stringResource(R.string.all_countries),
                                )
                            }
                    }
                    LazyColumn(
                        Modifier.weight(1f, fill = false),
                        contentPadding = PaddingValues(bottom = 24.dp),
                    ) {
                        if (selectedCountry == null) {
                            item {
                                Text(
                                    stringResource(R.string.globe_hint),
                                    Modifier.padding(horizontal = 24.dp, vertical = 8.dp),
                                    style = MaterialTheme.typography.bodyMedium,
                                )
                            }
                            items(countries, key = { it }) { code ->
                                ListItem(
                                    headlineContent = {
                                        Text(
                                            "${CountryParser.flag(code).orEmpty()} ${countryName(code, app.language)}"
                                        )
                                    },
                                    trailingContent = { Text(counts[code].toString()) },
                                    modifier = Modifier.clickable { selectedCountry = code },
                                )
                            }
                        } else items(artists, key = { it.artistID }) { ArtistRow(it) }
                    }
                }
            }
            val globe: @Composable (Modifier) -> Unit = { globeModifier ->
                val collection = data
                if (collection == null) Box(globeModifier) { Status() }
                else CountryGlobe(collection, globeModifier) { selectedCountry = it }
            }
            if (wide)
                Row(Modifier.fillMaxSize()) {
                    globe(Modifier.weight(1f).fillMaxHeight())
                    Surface(
                        Modifier.width(360.dp).fillMaxHeight(),
                        color = MaterialTheme.colorScheme.surfaceContainerLow,
                    ) {
                        detail()
                    }
                }
            else
                BottomSheetScaffold(
                    sheetPeekHeight = if (selectedCountry == null) 208.dp else 184.dp,
                    sheetContainerColor = MaterialTheme.colorScheme.surfaceContainerLow,
                    sheetContent = {
                        Box(Modifier.fillMaxWidth().heightIn(max = panelHeight)) { detail() }
                    },
                ) { padding ->
                    globe(Modifier.fillMaxSize().padding(bottom = padding.calculateBottomPadding()))
                }
        }
    }
}
