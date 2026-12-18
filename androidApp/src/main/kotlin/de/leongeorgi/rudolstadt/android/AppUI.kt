package de.leongeorgi.rudolstadt.android

import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.*
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfo
import androidx.compose.material3.adaptive.navigationsuite.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavHostController
import androidx.navigation.compose.*
import de.leongeorgi.rudolstadt.android.data.*
import de.leongeorgi.rudolstadt.discovery.ArtistPublicLink
import de.leongeorgi.rudolstadt.festival.*

internal data class AppUI(
    val model: AppModel,
    val state: AppState,
    val content: FestivalContent,
    val nav: NavHostController,
    val language: String,
    val artistSearch: TextFieldState,
    val onAccountLoginVisibilityChanged: (Boolean) -> Unit,
) {
    fun navigate(destination: String) = nav.navigate("${nav.currentSection().route}/$destination")

    fun artist(id: Long, event: Long? = null, scrollToHighlightedEvent: Boolean = false) {
        val query =
            listOfNotNull(
                event?.let { "event=$it" },
                "focus=true".takeIf { scrollToHighlightedEvent },
            )
        navigate("artist/$id" + if (query.isEmpty()) "" else "?${query.joinToString("&")}")
    }

    val showsEventDetails: Boolean
        get() = content.program.eventDetails != null || state.settings.alwaysShowEventDetails

    fun event(id: Long, fromArtist: Boolean = false) {
        content.events[id]?.let {
            when {
                showsEventDetails -> navigate("event/$id")
                fromArtist -> place(it.stage.placeKey, id)
                else -> artist(it.artist.artistID, id)
            }
        }
    }

    fun showPlaceOnMap(id: String) {
        navigate("stage-map/${Uri.encode(id)}")
    }

    fun place(id: String, event: Long? = null) =
        navigate("place/${Uri.encode(id)}" + (event?.let { "?event=$it" } ?: ""))
}

internal val LocalApp = staticCompositionLocalOf<AppUI> { error("App missing") }
internal val language: String
    @Composable get() = if (LocalConfiguration.current.locales[0].language == "de") "de" else "en"

@Composable
internal fun AppRoot(model: AppModel, state: AppState, incoming: Intent?, handled: () -> Unit) {
    val snackbar = remember { SnackbarHostState() }
    val context = LocalContext.current
    val error = stringResource(R.string.storage_error)
    LaunchedEffect(model, error) { model.storageErrors.collect { snackbar.showSnackbar(error) } }
    Surface(Modifier.fillMaxSize()) {
        if (state.settingsFailed || !state.settingsReady || state.content == null)
            AppStatusBar(overPhoto = false)
        if (state.settingsFailed) {
            Status(stringResource(R.string.storage_read_error), model::readSettings)
        } else if (!state.settingsReady) Status()
        else
            key(state.edition.key) {
                val nav = rememberNavController()
                val artistSearch = rememberTextFieldState()
                val content = state.content
                if (content == null) {
                    Status(
                        if (state.program.failed) stringResource(R.string.load_error) else null,
                        if (state.program.failed) ({ model.refresh(true) }) else null,
                    )
                } else {
                    var accountLoginVisible by remember { mutableStateOf(false) }
                    val ui =
                        AppUI(model, state, content, nav, language, artistSearch) {
                            accountLoginVisible = it
                        }
                    CompositionLocalProvider(LocalApp provides ui) {
                        LaunchedEffect(incoming, content) {
                            incoming ?: return@LaunchedEffect
                            if (
                                incoming.data?.toString()?.let(model.friends.controller::receive) ==
                                    true
                            ) {
                                if (!state.edition.supportsFirebaseFriends)
                                    model.selectEdition(Edition.current.key)
                                else {
                                    nav.selectSection(AppSection.MORE)
                                    nav.navigate("${AppSection.MORE.route}/friends") {
                                        launchSingleTop = true
                                    }
                                    handled()
                                }
                                return@LaunchedEffect
                            }
                            val link = incoming.data?.toString()?.let(ArtistPublicLink::parse)
                            if (link != null) {
                                val target =
                                    Edition.all.firstOrNull {
                                        it.year == link.year &&
                                            it.isRudolstadt
                                    }
                                if (target == null) {
                                    Toast.makeText(context, R.string.not_found, Toast.LENGTH_LONG)
                                        .show()
                                    handled()
                                } else if (target.key != state.edition.key)
                                    model.selectEdition(target.key)
                                else {
                                    if (content.artists[link.artistID] != null)
                                        ui.artist(
                                            link.artistID,
                                            link.selectedEventID(content.events.values.toList()),
                                            scrollToHighlightedEvent = true,
                                        )
                                    else
                                        Toast.makeText(
                                                context,
                                                R.string.not_found,
                                                Toast.LENGTH_LONG,
                                            )
                                            .show()
                                    handled()
                                }
                            } else if (incoming.hasExtra("newsID")) {
                                if (!state.edition.live) model.selectEdition(Edition.current.key)
                                else {
                                    nav.selectSection(AppSection.NEWS)
                                    ui.navigate("news/${incoming.getLongExtra("newsID", 0)}")
                                    handled()
                                }
                            } else handled()
                        }
                        val entry by nav.currentBackStackEntryAsState()
                        val route = entry?.destination?.route ?: AppSection.PROGRAM.route
                        if (!route.contains("/artist/")) AppStatusBar(overPhoto = false)
                        val selectedSection = nav.currentSection()
                        val news by model.news.state.collectAsStateWithLifecycle()
                        val unread =
                            news.items.count {
                                it.languageCode == language && it.newsID !in state.settings.readNews
                            }
                        val navigationType =
                            if (accountLoginVisible || route.contains("/stage-map/"))
                                NavigationSuiteType.None
                            else
                                NavigationSuiteScaffoldDefaults.navigationSuiteType(
                                    currentWindowAdaptiveInfo()
                                )
                        val body: @Composable () -> Unit = {
                            Box(Modifier.fillMaxSize()) {
                                FestivalNavHost(nav)
                                SnackbarHost(snackbar, Modifier.align(Alignment.BottomCenter))
                            }
                        }
                        NavigationSuiteScaffold(
                            navigationSuiteType = navigationType,
                            navigationItems = {
                                AppSection.entries.forEach { item ->
                                    val label = stringResource(item.label)
                                    NavigationSuiteItem(
                                        navigationSuiteType = navigationType,
                                        selected = selectedSection == item,
                                        onClick = {
                                            nav.selectSection(item)
                                        },
                                        icon = {
                                            BadgedBox(
                                                badge = {
                                                    if (
                                                        item == AppSection.NEWS &&
                                                            unread > 0 &&
                                                            state.edition.live
                                                    )
                                                        Badge { Text(unread.toString()) }
                                                }
                                            ) {
                                                Icon(item.icon, label)
                                            }
                                        },
                                        label = {
                                            Text(
                                                label,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis,
                                            )
                                        },
                                    )
                                }
                            },
                            content = body,
                        )
                    }
                }
            }
    }
}
