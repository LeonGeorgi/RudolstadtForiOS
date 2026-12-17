@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.fromHtml
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.festival.*

@Composable
internal fun Page(
    title: String,
    back: Boolean = true,
    actions: @Composable RowScope.() -> Unit = {},
    onBack: (() -> Unit)? = null,
    content: @Composable (Modifier) -> Unit,
) {
    val app = LocalApp.current
    var sourceDetails by remember { mutableStateOf(false) }
    if (sourceDetails) SourceDetails { sourceDetails = false }
    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column(
                        Modifier.then(
                            if (!back) Modifier.clickable { sourceDetails = true } else Modifier
                        )
                    ) {
                        Text(title, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        if (!back)
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                Text(
                                    "${editionName(app.state.edition, app.language)} ${app.state.edition.year}",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                                Icon(
                                    Icons.Default.Info,
                                    stringResource(R.string.data_status),
                                    Modifier.size(12.dp),
                                )
                            }
                    }
                },
                navigationIcon = {
                    if (back)
                        IconButton(
                            onClick = { if (onBack != null) onBack() else app.nav.popBackStack() }
                        ) {
                            Icon(Icons.AutoMirrored.Filled.ArrowBack, stringResource(R.string.back))
                        }
                },
                actions = actions,
            )
        }
    ) { padding ->
        content(Modifier.fillMaxSize().padding(padding))
    }
}

@Composable
internal fun Status(message: String? = null, retry: (() -> Unit)? = null) {
    Box(Modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            if (message == null) CircularProgressIndicator() else Text(message)
            retry?.let { Button(onClick = it) { Text(stringResource(R.string.retry)) } }
        }
    }
}

@Composable
private fun sourceLabel(): String {
    val s = LocalApp.current.state
    return when {
        s.edition.archive -> stringResource(R.string.archive)
        s.edition.experimental -> stringResource(R.string.experiment)
        s.program.snapshot?.source == ProgramSource.REMOTE ->
            stringResource(
                R.string.source_remote,
                s.program.snapshot.updatedAt?.let { dateTime(it, "d MMM HH:mm") }.orEmpty(),
            )
        s.program.snapshot?.source == ProgramSource.CACHE -> stringResource(R.string.source_cache)
        s.program.snapshot?.source == ProgramSource.STALE_CACHE -> stringResource(R.string.source_stale)
        else -> stringResource(R.string.source_bundle)
    }
}

@Composable
private fun SourceDetails(dismiss: () -> Unit) {
    val app = LocalApp.current
    AlertDialog(
        onDismissRequest = dismiss,
        icon = { Icon(Icons.Default.Info, null) },
        title = { Text(stringResource(R.string.data_status)) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("${editionName(app.state.edition, app.language)} ${app.state.edition.year}")
                Text(sourceLabel())
                if (app.state.program.failed)
                    Text(
                        stringResource(R.string.refresh_failed),
                        color = MaterialTheme.colorScheme.error,
                    )
                Text(
                    stringResource(R.string.festival_time, app.state.edition.definition.timeZoneID)
                )
            }
        },
        confirmButton = { TextButton(onClick = dismiss) { Text(stringResource(R.string.close)) } },
        dismissButton = {
            TextButton(
                onClick = {
                    app.model.refresh(true)
                    dismiss()
                }
            ) {
                Text(stringResource(R.string.refresh))
            }
        },
    )
}

@Composable
internal fun SourceNotice() {
    val s = LocalApp.current.state
    var details by remember { mutableStateOf(false) }
    val needsNotice =
        s.program.failed ||
            s.edition.archive ||
            s.edition.experimental ||
            s.program.snapshot?.source !in setOf(ProgramSource.REMOTE, ProgramSource.CACHE)
    if (needsNotice) {
        Surface(
            onClick = { details = true },
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp),
            color =
                if (s.program.failed) MaterialTheme.colorScheme.errorContainer
                else MaterialTheme.colorScheme.surfaceContainer,
            shape = MaterialTheme.shapes.medium,
        ) {
            Row(
                Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Icon(
                    if (s.program.failed) Icons.Default.CloudOff else Icons.Default.Info,
                    null,
                    Modifier.size(18.dp),
                )
                Text(
                    if (s.program.failed) stringResource(R.string.refresh_failed)
                    else "${s.edition.year} · ${sourceLabel()}",
                    Modifier.weight(1f),
                    style = MaterialTheme.typography.labelMedium,
                )
                Icon(
                    Icons.Default.ChevronRight,
                    stringResource(R.string.data_status),
                    Modifier.size(18.dp),
                )
            }
        }
    }
    if (s.program.refreshing) LinearProgressIndicator(Modifier.fillMaxWidth())
    if (details) SourceDetails { details = false }
}

@Composable
internal fun Heading(text: String) {
    Text(
        text,
        Modifier.padding(start = 16.dp, end = 16.dp, top = 20.dp, bottom = 8.dp),
        style = MaterialTheme.typography.titleMedium,
        color = MaterialTheme.colorScheme.primary,
    )
}

@Composable
internal fun Body(content: ProgramContent?) {
    val text = content?.texts?.text(language).orEmpty()
    if (text.isNotBlank())
        SelectionContainer {
            Text(
                if (content?.html == true) AnnotatedString.fromHtml(text)
                else AnnotatedString(text),
                Modifier.padding(16.dp),
                style = MaterialTheme.typography.bodyLarge,
            )
        }
}
