@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
internal fun FriendsHome(
    listState: LazyListState,
    appBarState: TopAppBarState,
    centered: Boolean,
    actions: @Composable RowScope.() -> Unit,
    content: LazyListScope.() -> Unit,
) {
    val app = LocalApp.current
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior(appBarState)
    Scaffold(
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        topBar = {
            LargeFlexibleTopAppBar(
                title = { Text(stringResource(R.string.firebase_friends_title)) },
                navigationIcon = {
                    IconButton(onClick = { app.nav.popBackStack() }) {
                        Icon(
                            Icons.AutoMirrored.Filled.ArrowBack,
                            stringResource(R.string.back),
                        )
                    }
                },
                actions = actions,
                scrollBehavior = scrollBehavior,
            )
        },
    ) { padding ->
        LazyColumn(
            Modifier.fillMaxSize()
                .padding(padding)
                .semantics { testTagsAsResourceId = true }
                .testTag("friends-home"),
            state = listState,
            contentPadding = PaddingValues(vertical = 12.dp),
            verticalArrangement = if (centered) Arrangement.Center else Arrangement.Top,
            content = content,
        )
    }
}

@Composable
internal fun EmptyFriendsContent(enabled: Boolean, invite: () -> Unit, scan: () -> Unit) {
    Column(
        modifier = Modifier.fillMaxWidth().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Icon(
            Icons.Default.People,
            contentDescription = null,
            modifier = Modifier.size(48.dp),
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Spacer(Modifier.height(12.dp))
        Text(
            stringResource(R.string.friends_ui_empty),
            modifier = Modifier.semantics { heading() },
            style =
                MaterialTheme.typography.headlineSmall.copy(
                    fontSize = 26.sp,
                    fontWeight = FontWeight.SemiBold,
                ),
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(12.dp))
        Text(
            stringResource(R.string.friends_ui_empty_description),
            modifier = Modifier.widthIn(max = 276.dp),
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            style = MaterialTheme.typography.bodyLarge,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(24.dp))
        Button(
            onClick = invite,
            modifier = Modifier.widthIn(min = 190.dp).heightIn(min = 56.dp),
            enabled = enabled,
        ) {
            Text(stringResource(R.string.firebase_friends_invite), textAlign = TextAlign.Center)
        }
        Spacer(Modifier.height(8.dp))
        TextButton(onClick = scan, enabled = enabled, modifier = Modifier.heightIn(min = 48.dp)) {
            Text(stringResource(R.string.friends_ui_scan), textAlign = TextAlign.Center)
        }
    }
}

@Composable
internal fun FriendsAddMenu(
    busy: Boolean,
    invite: () -> Unit,
    scan: () -> Unit,
) {
    var adding by remember { mutableStateOf(false) }
    Box {
        FilledTonalIconButton(
            onClick = { adding = true },
            enabled = !busy,
            modifier = Modifier.testTag("friends-add"),
        ) {
            Icon(Icons.Default.PersonAdd, stringResource(R.string.friends_ui_add))
        }
        ExpressiveContextMenu(expanded = adding, onDismissRequest = { adding = false }) {
            ExpressiveMenuGroup {
                ExpressiveMenuItem(
                    label = stringResource(R.string.firebase_friends_invite),
                    icon = Icons.Default.QrCode2,
                    enabled = !busy,
                    onClick = {
                        adding = false
                        invite()
                    },
                )
                ExpressiveMenuItem(
                    label = stringResource(R.string.friends_ui_scan),
                    icon = Icons.Default.QrCodeScanner,
                    enabled = !busy,
                    onClick = {
                        adding = false
                        scan()
                    },
                )
            }
        }
    }
}
