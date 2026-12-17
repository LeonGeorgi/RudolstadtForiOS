@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.profile.*

@Composable
internal fun ShareFriendInvitation(
    state: FriendsState,
    busy: Boolean,
    onBack: () -> Unit,
    onRenew: () -> Unit,
) {
    val context = LocalContext.current
    Page(stringResource(R.string.friends_ui_invitation), onBack = onBack) { modifier ->
        Column(
            modifier.verticalScroll(rememberScrollState()).padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(24.dp),
        ) {
            Text(stringResource(R.string.friends_ui_invite_hint))
            if (state.busy)
                CircularProgressIndicator(Modifier.align(Alignment.CenterHorizontally))
            else
                state.ownInvite?.let { url ->
                    FriendQRCode(url, Modifier.align(Alignment.CenterHorizontally))
                    Text(
                        stringResource(R.string.firebase_friends_invite_lifetime),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                    FriendActionButton(
                        stringResource(R.string.firebase_friends_share),
                        !busy,
                    ) {
                        share(context, url)
                    }
                }
            FriendFeedback(state)
            TextButton(
                onClick = onRenew,
                enabled = !busy,
                modifier = Modifier.align(Alignment.CenterHorizontally),
            ) {
                Text(stringResource(R.string.friends_ui_new_invite))
            }
        }
    }
}

@Composable
internal fun AcceptFriendInvitation(
    state: FriendsState,
    busy: Boolean,
    onBack: () -> Unit,
    onAccept: () -> Unit,
    onRetry: () -> Unit,
) {
    Page(stringResource(R.string.friends_ui_invitation), onBack = onBack) { modifier ->
        Column(
            modifier.verticalScroll(rememberScrollState()).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(24.dp),
        ) {
            Spacer(Modifier.height(8.dp))
            state.previewName?.let { friendName ->
                Icon(
                    Icons.Default.AccountCircle,
                    null,
                    Modifier.size(80.dp),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Text(friendName, style = MaterialTheme.typography.headlineSmall)
                Text(stringResource(R.string.friends_ui_invited_by, friendName))
                Text(
                    stringResource(R.string.firebase_friends_consent),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Spacer(Modifier.height(8.dp))
                FriendActionButton(
                    stringResource(R.string.friends_ui_accept),
                    !busy,
                    onAccept,
                )
            }
            FriendFeedback(state)
            if (state.error != null)
                TextButton(onClick = onRetry, enabled = !busy) {
                    Text(stringResource(R.string.retry))
                }
            TextButton(onClick = onBack, enabled = !busy) {
                Text(stringResource(R.string.firebase_friends_dismiss))
            }
        }
    }
}

@Composable
internal fun FriendScannerHelp(onBack: () -> Unit, onRetry: () -> Unit) {
    Page(stringResource(R.string.friends_ui_scan), onBack = onBack) { modifier ->
        Column(modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(24.dp)) {
            Card(shape = RoundedCornerShape(24.dp)) {
                Column(
                    Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp),
                ) {
                    Text(
                        stringResource(R.string.friends_ui_scanner_unavailable),
                        style = MaterialTheme.typography.titleLarge,
                    )
                    Text(stringResource(R.string.friends_ui_scanner_hint))
                }
            }
            FriendActionButton(stringResource(R.string.retry), action = onRetry)
        }
    }
}
