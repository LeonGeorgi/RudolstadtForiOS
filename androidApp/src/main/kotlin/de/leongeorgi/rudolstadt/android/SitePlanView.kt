@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
    androidx.compose.ui.ExperimentalComposeUiApi::class,
)

package de.leongeorgi.rudolstadt.android

import android.graphics.BitmapFactory
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

@Composable
internal fun SitePlanView(
    plan: SitePlan,
    places: List<ProgramPlace>,
    selected: String,
    preview: Boolean = false,
    onSelectPlace: ((String) -> Unit)? = null,
) {
    val app = LocalApp.current
    val shown = places.associateBy { it.placeKey }
    val background = plan.background ?: return
    val bitmap by
        produceState<androidx.compose.ui.graphics.ImageBitmap?>(null, background) {
            value =
                withContext(Dispatchers.IO) {
                    val name = background.resourceName + ".png"
                    FestivalContentLoader::class
                        .java
                        .getResourceAsStream("/FestivalBackup/$name")
                        ?.use { BitmapFactory.decodeStream(it)?.asImageBitmap() }
                }
        }
    var scale by rememberSaveable { mutableFloatStateOf(1f) }
    var offset by remember { mutableStateOf(Offset.Zero) }
    Column {
        Box(
            Modifier.weight(1f)
                .fillMaxWidth()
                .clipToBounds()
                .transformable(
                    rememberTransformableState { zoom, pan, _ ->
                        scale = (scale * zoom).coerceIn(1f, 5f)
                        offset = if (scale <= 1f) Offset.Zero else offset + pan
                    }
                )
        ) {
            BoxWithConstraints(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                val ratio = (background.width / background.height).toFloat()
                val width = (maxHeight * ratio).coerceAtMost(maxWidth)
                val density = LocalDensity.current
                LaunchedEffect(selected, width) {
                    val point =
                        plan.locations
                            .firstOrNull {
                                (it.stageID?.let { id -> "n:$id" } ?: "t:${it.id}") == selected
                            }
                            ?.point
                    if (point != null) {
                        scale = 2f
                        offset =
                            with(density) {
                                Offset(
                                    (width * (0.5 - point.x).toFloat() * scale).toPx(),
                                    (width / ratio * (point.y - 0.5).toFloat() * scale).toPx(),
                                )
                            }
                    }
                }
                Box(
                    Modifier.size(width, width / ratio).graphicsLayer {
                        scaleX = scale
                        scaleY = scale
                        translationX = offset.x
                        translationY = offset.y
                    }
                ) {
                    bitmap?.let {
                        Image(it, stringResource(R.string.site_plan), Modifier.fillMaxSize())
                    }
                    plan.locations.forEach { location ->
                        val point = location.point ?: return@forEach
                        val id = location.stageID?.let { "n:$it" } ?: "t:${location.id}"
                        val place = shown[id] ?: return@forEach
                        val title = place.names.text(app.language)
                        FilledIconButton(
                            onClick = {
                                if (preview) app.showPlaceOnMap(id)
                                else onSelectPlace?.invoke(id) ?: app.place(id)
                            },
                            modifier =
                                Modifier.offset(
                                        x = width * point.x.toFloat() - 24.dp,
                                        y = width / ratio * (1 - point.y).toFloat() - 24.dp,
                                    )
                                    .size(48.dp)
                                    .semantics { contentDescription = title },
                        ) {
                            if (location.reference != null)
                                Text(
                                    location.reference!!,
                                    style = MaterialTheme.typography.labelMedium,
                                )
                            else
                                Icon(
                                    if (location.category == "food") Icons.Default.Restaurant
                                    else Icons.Default.Info,
                                    null,
                                    Modifier.size(18.dp),
                                )
                        }
                    }
                }
            }
            if (!preview)
                IconButton(
                    onClick = {
                        scale = 1f
                        offset = Offset.Zero
                    },
                    Modifier.align(Alignment.TopEnd),
                ) {
                    Icon(Icons.Default.ZoomOutMap, stringResource(R.string.clear))
                }
        }
    }
}
