@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
    androidx.compose.ui.ExperimentalComposeUiApi::class,
)

package de.leongeorgi.rudolstadt.android

import android.Manifest
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.*
import androidx.lifecycle.compose.LocalLifecycleOwner
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*
import kotlin.math.roundToInt
import kotlinx.coroutines.delay
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.camera.CameraUpdateFactory
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.*
import org.maplibre.android.style.expressions.Expression.*
import org.maplibre.android.style.layers.*
import org.maplibre.android.style.layers.PropertyFactory.*
import org.maplibre.android.style.sources.GeoJsonSource
import org.maplibre.geojson.*

@Composable
private fun NativeMap(
    style: String,
    center: LatLng,
    zoom: Double,
    modifier: Modifier = Modifier,
    configure: (MapLibreMap, Style) -> Unit,
    update: (MapLibreMap) -> Unit = {},
) {
    val context = LocalContext.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val configureLatest by rememberUpdatedState(configure)
    val updateLatest by rememberUpdatedState(update)
    var map by remember { mutableStateOf<MapLibreMap?>(null) }
    var failed by remember { mutableStateOf(false) }
    var rendered by remember { mutableStateOf(false) }
    val view = remember {
        CityMap.initialize(context)
        MapView(context).apply {
            onCreate(null)
            addOnDidFailLoadingMapListener { failed = true }
            addOnDidFinishRenderingMapListener { complete ->
                if (complete && map != null) {
                    rendered = true
                    failed = false
                }
            }
            getMapAsync { native ->
                native.cameraPosition = CameraPosition.Builder().target(center).zoom(zoom).build()
                native.uiSettings.isAttributionEnabled = true
                native.setStyle(Style.Builder().fromUri(style)) { loaded ->
                    map = native
                    configureLatest(native, loaded)
                    updateLatest(native)
                }
            }
        }
    }
    LaunchedEffect(view) {
        delay(15_000)
        if (!rendered) failed = true
    }
    DisposableEffect(view, lifecycle) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_START -> view.onStart()
                Lifecycle.Event.ON_RESUME -> view.onResume()
                Lifecycle.Event.ON_PAUSE -> view.onPause()
                Lifecycle.Event.ON_STOP -> view.onStop()
                else -> Unit
            }
        }
        lifecycle.addObserver(observer)
        onDispose {
            lifecycle.removeObserver(observer)
            view.onPause()
            view.onStop()
            view.onDestroy()
        }
    }
    Box(
        modifier
            .testTag(
                if (rendered) "city-map-ready"
                else if (failed) "city-map-error" else "city-map-loading"
            )
            .semantics { testTagsAsResourceId = true }
    ) {
        AndroidView(
            factory = { view },
            modifier = Modifier.fillMaxSize(),
            update = { map?.let(updateLatest) },
        )
        if (!rendered && !failed) CircularProgressIndicator(Modifier.align(Alignment.Center))
        if (failed)
            Surface(Modifier.align(Alignment.TopCenter)) {
                Text(
                    stringResource(R.string.map_unavailable),
                    Modifier.padding(12.dp),
                    style = MaterialTheme.typography.bodySmall,
                )
            }
    }
}

@Composable
internal fun FestivalMap(
    places: List<ProgramPlace>,
    selected: String,
    modifier: Modifier,
    preview: Boolean = false,
    onSelectPlace: ((String) -> Unit)? = null,
) {
    val app = LocalApp.current
    val context = LocalContext.current
    var locationRequested by rememberSaveable { mutableStateOf(false) }
    var locationRequest by remember { mutableIntStateOf(0) }
    var focusLocation by remember { mutableStateOf(false) }
    val location = rememberMapLocation(locationRequested && !preview, locationRequest)
    val permission =
        rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) {
            result ->
            if (result.values.any { it }) {
                locationRequested = true
                focusLocation = true
            } else Toast.makeText(context, R.string.location_denied, Toast.LENGTH_LONG).show()
        }
    val features =
        remember(places) {
            FeatureCollection.fromFeatures(
                places
                    .filter { it.hasUsableLocation }
                    .map { place ->
                        Feature.fromGeometry(Point.fromLngLat(place.longitude, place.latitude))
                            .apply {
                                addStringProperty("id", place.placeKey)
                                addStringProperty("marker", place.placeKey)
                            }
                    }
            )
        }
    var currentFeatures by remember { mutableStateOf<FeatureCollection?>(null) }
    var lastSelected by remember { mutableStateOf("") }
    var lastLocation by remember { mutableStateOf<android.location.Location?>(null) }
    val dark = MaterialTheme.colorScheme.surface.luminance() < 0.5f
    var appliedDark by remember { mutableStateOf<Boolean?>(null) }
    val color = FestivalMapStyle.marker
    val markerText = FestivalMapStyle.markerForeground
    val density = LocalDensity.current.density
    val markers =
        remember(app.content, color, markerText, density) {
            app.content.program.places.associate { place ->
                place.placeKey to placeMarker(place, color, markerText, density)
            }
        }
    Box(modifier) {
        NativeMap(
            CityMap.styleUrl,
            LatLng(50.7201, 11.3390),
            14.5,
            Modifier.fillMaxSize(),
            configure = { map, style ->
                FestivalMapStyle.apply(style, dark)
                appliedDark = dark
                style.addSource(GeoJsonSource("places", features))
                markers.forEach { (id, bitmap) -> style.addImage(id, bitmap) }
                style.addLayer(
                    SymbolLayer("places", "places")
                        .withProperties(
                            iconImage(get("marker")),
                            iconAllowOverlap(true),
                            iconIgnorePlacement(true),
                            iconSize(1f),
                        )
                )
                if (preview) {
                    map.uiSettings.isScrollGesturesEnabled = false
                    map.uiSettings.isZoomGesturesEnabled = false
                    map.uiSettings.isRotateGesturesEnabled = false
                }
                style.addSource(GeoJsonSource("location"))
                style.addLayer(
                    CircleLayer("location", "location")
                        .withProperties(
                            circleRadius(7f),
                            circleColor("#1976d2"),
                            circleStrokeWidth(3f),
                            circleStrokeColor("#ffffff"),
                        )
                )
                map.addOnMapClickListener { coordinate ->
                    val point = map.projection.toScreenLocation(coordinate)
                    val match =
                        map.queryRenderedFeatures(
                                android.graphics.RectF(
                                    point.x - 20,
                                    point.y - 20,
                                    point.x + 20,
                                    point.y + 20,
                                ),
                                "places",
                            )
                            .firstOrNull()
                    match?.getStringProperty("id")?.let {
                        if (preview) app.showPlaceOnMap(it)
                        else onSelectPlace?.invoke(it) ?: app.place(it)
                    }
                    match != null
                }
            },
            update = { map ->
                if (appliedDark != dark)
                    map.style?.let {
                        FestivalMapStyle.apply(it, dark)
                        appliedDark = dark
                    }
                map.style
                    ?.getLayerAs<SymbolLayer>("places")
                    ?.setProperties(
                        iconSize(
                            switchCase(
                                eq(get("id"), literal(selected)),
                                literal(1.25f),
                                literal(1f),
                            )
                        )
                    )
                if (currentFeatures !== features) {
                    map.style?.getSourceAs<GeoJsonSource>("places")?.setGeoJson(features)
                    currentFeatures = features
                }
                if (selected != lastSelected) {
                    app.content.places[selected]
                        ?.takeIf { it.hasUsableLocation }
                        ?.let {
                            map.animateCamera(
                                CameraUpdateFactory.newLatLngZoom(
                                    LatLng(it.latitude, it.longitude),
                                    if (preview) 15.8 else 16.5,
                                )
                            )
                        }
                    lastSelected = selected
                }
                if (lastLocation !== location.location) {
                    val fix = location.location
                    map.style
                        ?.getSourceAs<GeoJsonSource>("location")
                        ?.setGeoJson(
                            if (fix == null) FeatureCollection.fromFeatures(emptyList())
                            else
                                FeatureCollection.fromFeatures(
                                    listOf(
                                        Feature.fromGeometry(
                                            Point.fromLngLat(fix.longitude, fix.latitude)
                                        )
                                    )
                                )
                        )
                    lastLocation = fix
                }
                if (focusLocation)
                    location.location?.let { fix ->
                        map.animateCamera(
                            CameraUpdateFactory.newLatLngZoom(
                                LatLng(fix.latitude, fix.longitude),
                                16.0,
                            )
                        )
                        focusLocation = false
                    }
            },
        )
        if (!preview) {
            val locationLabel = stringResource(R.string.location)
            if (location.unavailable)
                Surface(
                    Modifier.align(Alignment.TopStart).padding(12.dp),
                    color = MaterialTheme.colorScheme.errorContainer,
                    shape = MaterialTheme.shapes.medium,
                ) {
                    Text(
                        stringResource(R.string.location_unavailable),
                        Modifier.widthIn(max = 220.dp).padding(12.dp),
                        style = MaterialTheme.typography.bodySmall,
                    )
                }
            SmallFloatingActionButton(
                onClick = {
                    if (hasLocationPermission(context)) {
                        locationRequested = true
                        locationRequest++
                        focusLocation = true
                    } else
                        permission.launch(
                            arrayOf(
                                Manifest.permission.ACCESS_FINE_LOCATION,
                                Manifest.permission.ACCESS_COARSE_LOCATION,
                            )
                        )
                },
                modifier =
                    Modifier.align(Alignment.TopEnd).padding(16.dp).semantics {
                        contentDescription = locationLabel
                    },
            ) {
                if (location.locating)
                    CircularProgressIndicator(Modifier.size(24.dp), strokeWidth = 2.dp)
                else Icon(Icons.Default.MyLocation, null)
            }
        }
    }
}

private fun placeMarker(
    place: ProgramPlace,
    color: Int,
    foreground: Int,
    density: Float,
): android.graphics.Bitmap {
    val size = (34 * density).roundToInt()
    val bitmap =
        android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
    val canvas = android.graphics.Canvas(bitmap)
    val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
    paint.color = FestivalMapStyle.markerForeground
    canvas.drawCircle(size / 2f, size / 2f, size / 2f, paint)
    paint.color = color
    canvas.drawCircle(size / 2f, size / 2f, size / 2f - 2 * density, paint)
    paint.color = foreground
    paint.textSize = 15 * density
    paint.typeface =
        android.graphics.Typeface.create(
            android.graphics.Typeface.DEFAULT,
            android.graphics.Typeface.BOLD,
        )
    paint.textAlign = android.graphics.Paint.Align.CENTER
    val label =
        place.stageCode
            ?: when (place.mapGrouping?.categoryID) {
                "parking" -> "P"
                "food" -> "♨"
                "toilets" -> "WC"
                "firstAid" -> "+"
                "entrance" -> "→"
                else -> "i"
            }
    canvas.drawText(label, size / 2f, size / 2f - (paint.ascent() + paint.descent()) / 2, paint)
    return bitmap
}
