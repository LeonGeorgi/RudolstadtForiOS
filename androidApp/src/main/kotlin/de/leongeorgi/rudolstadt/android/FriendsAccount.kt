@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.profile.*

@Composable
internal fun FriendsProfileMenu(
    busy: Boolean,
    showAsText: Boolean,
    name: String,
    hue: Double,
    active: Boolean,
    isKeyAccount: Boolean,
    edit: () -> Unit,
    key: () -> Unit,
    signOut: () -> Unit,
    delete: () -> Unit,
) {
    var expanded by remember { mutableStateOf(false) }
    val profileLabel = stringResource(R.string.friends_ui_profile)
    Box {
        if (showAsText) {
            TextButton(onClick = { expanded = true }, enabled = !busy) {
                Text(stringResource(R.string.account_title))
            }
        } else {
            IconButton(
                onClick = { expanded = true },
                enabled = !busy,
                modifier = Modifier.testTag("friends-profile").semantics {
                    contentDescription = profileLabel
                },
            ) {
                ProfileBadgeAvatar(name, hue, 40.dp)
            }
        }
        ExpressiveContextMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
            ExpressiveMenuGroup {
                if (active) {
                    ExpressiveMenuItem(
                        label = stringResource(R.string.friends_ui_edit_profile),
                        icon = Icons.Default.Edit,
                        enabled = !busy,
                        onClick = {
                            expanded = false
                            edit()
                        },
                    )
                }
                if (isKeyAccount) {
                    ExpressiveMenuItem(
                        label = stringResource(R.string.account_key_title),
                        icon = Icons.Default.Key,
                        enabled = !busy,
                        onClick = {
                            expanded = false
                            key()
                        },
                    )
                }
                ExpressiveMenuItem(
                    label = stringResource(R.string.firebase_friends_sign_out),
                    icon = Icons.AutoMirrored.Filled.Logout,
                    enabled = !busy,
                    onClick = {
                        expanded = false
                        signOut()
                    },
                )
            }
            ExpressiveMenuGroup {
                ExpressiveMenuItem(
                    label = stringResource(R.string.account_delete_short),
                    icon = Icons.Default.DeleteOutline,
                    enabled = !busy,
                    destructive = true,
                    onClick = {
                        expanded = false
                        delete()
                    },
                )
            }
        }
    }
}

@Composable
internal fun AccountDeletionFeedback(state: AccountDeletionState, retry: () -> Unit) {
    state.problem?.let {
        val message = when (it) {
            AccountDeletionProblem.LOCAL_STORAGE -> R.string.account_delete_error_local
            AccountDeletionProblem.AUTHENTICATION -> R.string.account_delete_error_auth
            AccountDeletionProblem.CONNECTION -> R.string.account_delete_error_connection
        }
        Text(stringResource(message), color = MaterialTheme.colorScheme.error)
    }
    if (state.pending) {
        Text(stringResource(R.string.account_delete_pending))
        TextButton(onClick = retry, enabled = !state.busy) {
            Text(stringResource(R.string.account_delete_retry))
        }
    }
    if (state.busy) CircularProgressIndicator()
}

@Composable
internal fun DeleteAccountConfirmation(
    busy: Boolean,
    onDismiss: () -> Unit,
    onConfirm: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.account_delete_title)) },
        text = { Text(stringResource(R.string.account_delete_warning)) },
        confirmButton = {
            TextButton(
                onClick = onConfirm,
                enabled = !busy,
                colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error),
            ) {
                Text(stringResource(R.string.account_delete_action))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.account_cancel))
            }
        },
    )
}

@Composable
internal fun RemoveFriendConfirmation(
    busy: Boolean,
    onDismiss: () -> Unit,
    onConfirm: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.firebase_friends_remove)) },
        text = { Text(stringResource(R.string.firebase_friends_remove_consent)) },
        confirmButton = {
            TextButton(
                onClick = onConfirm,
                enabled = !busy,
            ) {
                Text(stringResource(R.string.firebase_friends_remove))
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.account_cancel))
            }
        },
    )
}
