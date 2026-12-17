@file:OptIn(
    androidx.compose.material3.ExperimentalMaterial3Api::class,
    androidx.compose.material3.ExperimentalMaterial3ExpressiveApi::class,
)

package de.leongeorgi.rudolstadt.android

import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.pager.PagerState
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.leongeorgi.rudolstadt.discovery.FriendRecommendation
import de.leongeorgi.rudolstadt.profile.*

@Composable
internal fun FriendRecommendationsPage(
    recommendations: List<FriendRecommendation>,
    friendProfiles: List<SharedProfile>,
    onBack: () -> Unit,
) {
    Page(stringResource(R.string.friends_ui_recommendations_title), onBack = onBack) {
        modifier ->
        LazyColumn(
            modifier,
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            if (recommendations.isEmpty())
                item { Text(stringResource(R.string.friends_ui_recommendations_empty)) }
            items(recommendations, key = { it.artistID }) {
                FriendRecommendationRow(it, friendProfiles)
            }
        }
    }
}

@Composable
internal fun AllFriendsPage(
    state: FriendsState,
    listState: LazyListState,
    onBack: () -> Unit,
    retry: () -> Unit,
    openFriend: (FriendConnection) -> Unit,
    requestFriendRemoval: ((FriendConnection) -> Unit)?,
) {
    Page(stringResource(R.string.friends_ui_all), onBack = onBack) { modifier ->
        LazyColumn(
            modifier,
            state = listState,
            contentPadding = PaddingValues(vertical = 16.dp),
        ) {
            if (state.error != null || state.busy)
                item {
                    Box(Modifier.padding(horizontal = 16.dp).padding(bottom = 12.dp)) {
                        FriendFeedback(state, retry = retry)
                    }
                }
            if (state.connections.isEmpty())
                item {
                    Text(
                        stringResource(R.string.friends_ui_empty),
                        Modifier.padding(16.dp),
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            itemsIndexed(state.connections, key = { _, friend -> friend.uid }) {
                index,
                friend ->
                FriendListSegment(
                    connection = friend,
                    index = index,
                    count = state.connections.size,
                    open = { openFriend(friend) },
                    remove = requestFriendRemoval?.let { request -> { request(friend) } },
                )
            }
        }
    }
}

internal fun LazyListScope.friendSuggestions(
    recommendations: List<FriendRecommendation>,
    friendProfiles: List<SharedProfile>,
    showAll: () -> Unit,
) {
    item {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(R.string.friends_ui_recommendations),
                Modifier.weight(1f),
                style = MaterialTheme.typography.titleLarge,
            )
            TextButton(
                onClick = showAll,
                modifier = Modifier.testTag("friends-recommendations"),
            ) {
                Text(stringResource(R.string.friends_ui_see_all))
            }
        }
    }
    if (recommendations.isEmpty())
        item {
            Text(
                stringResource(R.string.friends_ui_recommendations_empty),
                Modifier.padding(24.dp),
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    else
        item {
            BoxWithConstraints(Modifier.fillMaxWidth().padding(top = 8.dp)) {
                val rowState = rememberLazyListState()
                LazyRow(
                    state = rowState,
                    flingBehavior =
                        rememberSnapFlingBehavior(rowState, SnapPosition.Start),
                    contentPadding =
                        PaddingValues(
                            start = 16.dp,
                            end =
                                (maxWidth - 224.dp - 16.dp).coerceAtLeast(
                                    16.dp
                                ),
                        ),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    items(recommendations.take(12), key = { it.artistID }) {
                        FriendRecommendationTile(it, friendProfiles)
                    }
                }
            }
        }
}

internal fun LazyListScope.friendConnections(
    connections: List<FriendConnection>,
    friendPagerState: PagerState,
    openFriend: (FriendConnection) -> Unit,
    requestFriendRemoval: ((FriendConnection) -> Unit)?,
    showAll: () -> Unit,
) {
    item {
        val allFriendsLabel = stringResource(R.string.friends_ui_all)
        Row(
            Modifier.fillMaxWidth()
                .padding(horizontal = 16.dp)
                .padding(top = 20.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(
                stringResource(
                    R.string.friends_ui_count,
                    connections.size,
                ),
                Modifier.weight(1f).semantics { heading() },
                style = MaterialTheme.typography.titleLarge,
            )
            TextButton(
                onClick = showAll,
                modifier =
                    Modifier.testTag("friends-all").semantics {
                        contentDescription = allFriendsLabel
                    },
            ) {
                Text(stringResource(R.string.friends_ui_see_all))
            }
        }
    }
    item {
        FriendProfilePager(
            connections,
            friendPagerState,
            open = openFriend,
            remove = requestFriendRemoval,
        )
    }
    item { Spacer(Modifier.height(24.dp)) }
}
