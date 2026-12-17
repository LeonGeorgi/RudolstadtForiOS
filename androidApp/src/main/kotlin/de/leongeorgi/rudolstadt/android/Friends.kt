@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import de.leongeorgi.rudolstadt.profile.*

private enum class FriendsPage {
    HOME,
    INVITATION,
    ACCEPT,
    RECOMMENDATIONS,
    ALL_FRIENDS,
    DETAIL,
    CAMERA,
}

@Composable
internal fun FriendsScreen() {
    AccountRequired { FriendsContent() }
}

@Composable
private fun FriendsContent() {
    val app = LocalApp.current
    val service = app.model.friends.controller
    val state by service.state.collectAsStateWithLifecycle()
    val keyState by app.model.friends.keys.state.collectAsStateWithLifecycle()
    val deletionController = app.model.accountDeletion
    val deletion by deletionController.state.collectAsStateWithLifecycle()
    val edition = app.state.edition
    val accountSync = app.model.ownProfile.controller
    val account by accountSync.state.collectAsStateWithLifecycle()
    val syncController = app.model.profileSync(edition)
    val sync by syncController.state.collectAsStateWithLifecycle()
    val busy = state.busy || keyState.busy || deletion.busy || deletion.pending
    val canSaveProfile = !busy && state.uid != null && account.uid == state.uid
    val context = LocalContext.current
    val focusManager = LocalFocusManager.current
    var page by rememberSaveable(state.uid) { mutableStateOf(FriendsPage.HOME) }
    var detailReturnPage by rememberSaveable(state.uid) { mutableStateOf(FriendsPage.HOME) }
    var selectedUID by rememberSaveable(state.uid) { mutableStateOf<String?>(null) }
    var detailSection by
        rememberSaveable(state.uid, selectedUID) {
            mutableStateOf<FriendProfileSection?>(null)
        }
    val friendOverviewState = key(state.uid, selectedUID) { rememberLazyListState() }
    val homeListState = key(state.uid) { rememberLazyListState() }
    val homeAppBarState = key(state.uid) { rememberTopAppBarState() }
    val allFriendsListState = key(state.uid) { rememberLazyListState() }
    val friendPagerState = key(state.uid) { rememberPagerState { state.connections.size } }
    var removing by remember(state.uid) { mutableStateOf<FriendConnection?>(null) }
    val requestFriendRemoval: ((FriendConnection) -> Unit)? =
        if (busy) null else { friend -> removing = friend }
    var editingProfile by rememberSaveable(state.uid) { mutableStateOf(false) }
    var setupName by rememberSaveable(state.uid) { mutableStateOf("") }
    var setupHue by rememberSaveable(state.uid) { mutableDoubleStateOf(ProfileReducer.defaultHue) }
    var choosingBadgeColor by rememberSaveable(state.uid) { mutableStateOf(false) }
    var deletingAccount by remember(state.uid) { mutableStateOf(false) }
    val identityName = state.identity?.name ?: account.profile.badgeName.orEmpty()
    val identityHue = state.identity?.hue ?: account.profile.badgeHue
    val syncProblem = sync.problem
    val friendProfiles =
        when {
            edition.live -> state.friends
            edition.friendsEdition == state.archiveEdition -> state.archiveFriends
            else -> emptyList()
        }
    val recommendations = rememberFriendRecommendations(friendProfiles)
    val profileMenu: @Composable (Boolean) -> Unit = { showAsText ->
        FriendsProfileMenu(
            busy = busy,
            showAsText = showAsText,
            name = identityName,
            hue = identityHue,
            active = state.active,
            isKeyAccount = keyState.isKeyAccount,
            edit = { editingProfile = true },
            key = { app.navigate("account/key") },
            signOut = service::signOut,
            delete = { deletingAccount = true },
        )
    }
    val profileActions: @Composable RowScope.() -> Unit = {
        IconButton(
            onClick = syncController::retry,
            enabled =
                !busy &&
                    state.uid != null &&
                    (sync.phase == OwnProfilePhase.READY || sync.problem != null),
        ) {
            Icon(Icons.Default.Sync, stringResource(R.string.profile_sync_now))
        }
        profileMenu(false)
    }

    fun back() {
        if (page == FriendsPage.DETAIL && detailSection != null) {
            detailSection = null
            return
        }
        if (page == FriendsPage.ACCEPT) service.dismissInvite()
        page = if (page == FriendsPage.DETAIL) detailReturnPage else FriendsPage.HOME
    }
    fun openFriend(friend: FriendConnection) {
        detailReturnPage = page
        selectedUID = friend.uid
        detailSection = null
        page = FriendsPage.DETAIL
    }
    fun createInvitation() {
        page = FriendsPage.INVITATION
        service.createInvite()
    }
    fun saveProfile(name: String, hue: Double) {
        if (
            !canSaveProfile ||
                service.current.uid != state.uid ||
                accountSync.current.uid != state.uid
        )
            return
        val selected = accountSync.current.profile.copy(badgeName = name, badgeHue = hue)
        accountSync.mutate(ProfileMutation.UpdateBadge(name = name, hue = hue))
        service.activate(selected)
    }
    fun scan() {
        GmsBarcodeScanning.getClient(context)
            .startScan()
            .addOnSuccessListener {
                if (!service.receive(it.rawValue.orEmpty())) service.invalidLink()
            }
            .addOnFailureListener { page = FriendsPage.CAMERA }
    }

    LaunchedEffect(state.active, state.invitation) {
        if (state.active && state.invitation != null) page = FriendsPage.ACCEPT
        else if (page == FriendsPage.ACCEPT) page = FriendsPage.HOME
    }
    LaunchedEffect(page, state.invitation, state.busy, state.active) {
        if (
            page == FriendsPage.ACCEPT &&
                state.active &&
                !state.busy &&
                state.previewName == null &&
                state.error == null
        )
            service.previewInvite()
    }
    BackHandler(page != FriendsPage.HOME && state.active) { back() }
    BackHandler(!state.active && state.identityLoaded && choosingBadgeColor && !deletion.pending) {
        if (!busy) choosingBadgeColor = false
    }

    if (deletion.pending) {
        Page(stringResource(R.string.firebase_friends_title)) { modifier ->
            Column(modifier.padding(24.dp)) {
                AccountDeletionFeedback(deletion, deletionController::retry)
            }
        }
        return
    }
    if (!app.model.friends.configured) {
        Page(stringResource(R.string.firebase_friends_title)) { modifier ->
            Text(stringResource(R.string.firebase_friends_unavailable), modifier.padding(24.dp))
        }
        return
    }

    when {
        !state.active -> {
            val title =
                when {
                    !state.identityLoaded -> R.string.firebase_friends_title
                    choosingBadgeColor -> R.string.friends_ui_color
                    else -> R.string.friends_ui_setup
                }
            val cleanName = setupName.trim()
            Page(
                stringResource(title),
                onBack =
                    if (state.identityLoaded && choosingBadgeColor) {
                        { if (!busy) choosingBadgeColor = false }
                    } else null,
            ) { modifier ->
                Column(
                    modifier.imePadding().verticalScroll(rememberScrollState()).padding(24.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp),
                ) {
                    if (state.identityLoaded) {
                        if (choosingBadgeColor) {
                            ProfileHueWheel(
                                cleanName,
                                setupHue,
                                { setupHue = it },
                                Modifier.align(Alignment.CenterHorizontally),
                            )
                            Text(stringResource(R.string.friends_ui_color_hint))
                        } else {
                            ProfileBadgeAvatar(
                                cleanName,
                                ProfileReducer.defaultHue,
                                112.dp,
                                Modifier.align(Alignment.CenterHorizontally)
                                    .clearAndSetSemantics {},
                            )
                            Text(
                                stringResource(R.string.friends_ui_name_prompt),
                                style = MaterialTheme.typography.titleMedium,
                            )
                            OutlinedTextField(
                                setupName,
                                { setupName = it.take(40) },
                                Modifier.fillMaxWidth(),
                                label = { Text(stringResource(R.string.friends_ui_name)) },
                                singleLine = true,
                            )
                        }
                        FriendActionButton(
                            stringResource(R.string.save),
                            !busy &&
                                cleanName.isNotEmpty() &&
                                (!choosingBadgeColor || canSaveProfile),
                        ) {
                            if (choosingBadgeColor) saveProfile(cleanName, setupHue)
                            else {
                                focusManager.clearFocus()
                                setupName = cleanName
                                choosingBadgeColor = true
                            }
                        }
                    } else if (state.error == null && !state.busy) {
                        CircularProgressIndicator(Modifier.align(Alignment.CenterHorizontally))
                    }
                    profileMenu(true)
                    AccountDeletionFeedback(deletion, deletionController::retry)
                    syncProblem?.let {
                        Text(
                            stringResource(it.androidString),
                            color = MaterialTheme.colorScheme.error,
                        )
                        TextButton(onClick = syncController::retry, enabled = !busy) {
                            Text(stringResource(R.string.profile_sync_retry))
                        }
                    }
                    FriendFeedback(state)
                }
            }
        }
        page == FriendsPage.INVITATION ->
            ShareFriendInvitation(state, busy, onBack = ::back, onRenew = service::createInvite)
        page == FriendsPage.ACCEPT ->
            AcceptFriendInvitation(
                state,
                busy,
                onBack = ::back,
                onAccept = service::acceptInvite,
                onRetry = service::previewInvite,
            )
        page == FriendsPage.CAMERA -> FriendScannerHelp(onBack = ::back, onRetry = ::scan)
        page == FriendsPage.RECOMMENDATIONS ->
            FriendRecommendationsPage(recommendations, onBack = ::back)
        page == FriendsPage.ALL_FRIENDS ->
            AllFriendsPage(
                state,
                allFriendsListState,
                onBack = ::back,
                retry = service::retryPublish,
                openFriend = ::openFriend,
                requestFriendRemoval = requestFriendRemoval,
            )
        page == FriendsPage.DETAIL -> {
            val uid = selectedUID
            val friend = state.connections.firstOrNull { it.uid == uid }
            val name = friend?.name ?: stringResource(R.string.firebase_friends_details)
            val section = detailSection
            Page(
                section?.let { friendProfileSectionTitle(it, name) } ?: name,
                onBack = ::back,
            ) { modifier ->
                FriendDetail(
                    modifier = modifier,
                    connection = friend,
                    profile = friendProfiles.firstOrNull { it.profileID == uid },
                    section = section,
                    overviewState = friendOverviewState,
                    onOpenSection = { detailSection = it },
                )
            }
        }
        else -> {
            val showAccountFeedback =
                deletion.problem != null || deletion.busy || syncProblem != null
            val showFriendsFeedback = state.error != null || state.busy
            FriendsHome(
                listState = homeListState,
                appBarState = homeAppBarState,
                centered =
                    state.connections.isEmpty() && !showAccountFeedback && !showFriendsFeedback,
                actions = {
                    FriendsAddMenu(busy, invite = ::createInvitation, scan = ::scan)
                    profileActions()
                },
            ) {
                if (showAccountFeedback)
                    item {
                        Column(
                            Modifier.padding(horizontal = 16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            AccountDeletionFeedback(deletion, deletionController::retry)
                            syncProblem?.let {
                                Text(
                                    stringResource(it.androidString),
                                    color = MaterialTheme.colorScheme.error,
                                )
                            }
                        }
                    }
                if (showFriendsFeedback)
                    item {
                        Box(Modifier.padding(horizontal = 16.dp)) {
                            FriendFeedback(state, retry = service::retryPublish)
                        }
                    }
                if (state.connections.isEmpty()) {
                    item {
                        EmptyFriendsContent(
                            enabled = !busy,
                            invite = ::createInvitation,
                            scan = ::scan,
                        )
                    }
                } else {
                    friendSuggestions(recommendations) {
                        page = FriendsPage.RECOMMENDATIONS
                    }
                    friendConnections(
                        state.connections,
                        friendPagerState,
                        ::openFriend,
                        requestFriendRemoval,
                    ) {
                        page = FriendsPage.ALL_FRIENDS
                    }
                }
            }
        }
    }
    if (state.active && editingProfile) {
        FriendProfileEditor(
            initialName = identityName,
            initialHue = identityHue,
            busy = !canSaveProfile,
            onDismiss = { editingProfile = false },
            onSave = { name, hue ->
                editingProfile = false
                saveProfile(name, hue)
            },
        )
    }
    if (deletingAccount) {
        FriendConfirmation(
            R.string.account_delete_title,
            R.string.account_delete_warning,
            busy,
            action = R.string.account_delete_action,
            destructive = true,
            onDismiss = { deletingAccount = false },
        ) {
            deletingAccount = false
            app.model.friends.keys.hideKey()
            (context as? Activity)?.let { activity ->
                deletionController.deleteAccount { owner, completed ->
                    app.model.friends.prepareAccountDeletion(activity, owner, completed)
                }
            }
        }
    }
    removing?.let { friend ->
        FriendConfirmation(
            R.string.firebase_friends_remove,
            R.string.firebase_friends_remove_consent,
            busy,
            onDismiss = { removing = null },
        ) {
            service.removeFriend(friend.uid)
            removing = null
        }
    }
}
