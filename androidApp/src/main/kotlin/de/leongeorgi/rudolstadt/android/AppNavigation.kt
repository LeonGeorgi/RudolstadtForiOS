package de.leongeorgi.rudolstadt.android

import androidx.annotation.StringRes
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.EventNote
import androidx.compose.material.icons.filled.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.navigation.NavDestination.Companion.hierarchy
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.navArgument
import androidx.navigation.navigation

internal enum class AppSection(
    val route: String,
    @StringRes val label: Int,
    val icon: ImageVector,
    val home: @Composable () -> Unit,
) {
    MAP("map", R.string.locations_title, Icons.Default.Map, { MapScreen() }),
    PROGRAM(
        "program",
        R.string.schedule_title,
        Icons.AutoMirrored.Filled.EventNote,
        { ScheduleScreen() },
    ),
    ARTISTS("artists", R.string.artists_title, Icons.Default.Groups, { ArtistsScreen() }),
    NEWS("news", R.string.news_title, Icons.Default.Newspaper, { NewsScreen() }),
    MORE("more", R.string.more_title, Icons.Default.MoreHoriz, { MoreScreen() }),
}

internal fun NavHostController.currentSection(): AppSection =
    currentDestination?.hierarchy?.firstNotNullOfOrNull { destination ->
        AppSection.entries.firstOrNull { it.route == destination.route }
    } ?: AppSection.PROGRAM

/** Nested graphs give each primary destination its own restorable back stack. */
internal fun NavHostController.selectSection(section: AppSection) {
    if (currentSection() == section) return
    navigate(section.route) {
        popUpTo(graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }
}

@Composable
internal fun FestivalNavHost(nav: NavHostController) {
    NavHost(nav, AppSection.PROGRAM.route) {
        AppSection.entries.forEach { item ->
            val section = item.route
            navigation(startDestination = "$section/home", route = section) {
                composable("$section/home") { item.home() }
                composable("$section/stage-map/{id}") {
                    MapScreen(it.arguments?.getString("id").orEmpty(), back = true)
                }
                val eventArgument =
                    listOf(
                        navArgument("event") {
                            type = NavType.LongType
                            defaultValue = -1L
                        }
                    )
                composable(
                    "$section/artist/{id}?event={event}&focus={focus}",
                    arguments =
                        eventArgument +
                            navArgument("focus") {
                                type = NavType.BoolType
                                defaultValue = false
                            },
                ) {
                    ArtistScreen(
                        it.arguments?.getString("id")?.toLongOrNull(),
                        it.arguments?.getLong("event")?.takeIf { value -> value >= 0 },
                        scrollToHighlightedEvent = it.arguments?.getBoolean("focus") == true,
                    )
                }
                composable("$section/place/{id}?event={event}", arguments = eventArgument) {
                    PlaceScreen(
                        it.arguments?.getString("id"),
                        it.arguments?.getLong("event")?.takeIf { value -> value >= 0 },
                    )
                }
                composable("$section/event/{id}") {
                    ConcertDetailScreen(it.arguments?.getString("id")?.toLongOrNull())
                }
                composable("$section/country/{code}") {
                    CountryScreen(it.arguments?.getString("code").orEmpty())
                }
                composable("$section/tag/{id}") {
                    TagScreen(it.arguments?.getString("id").orEmpty())
                }
                composable("$section/world") { WorldScreen() }
                composable("$section/genre/{id}") {
                    GenreScreen(it.arguments?.getString("id").orEmpty())
                }
                composable("$section/news/{id}") {
                    NewsDetail(it.arguments?.getString("id")?.toLongOrNull())
                }
                composable("$section/settings") { SettingsScreen() }
                composable(
                    "$section/personal-plan?day={day}",
                    arguments =
                        listOf(
                            navArgument("day") {
                                type = NavType.StringType
                                defaultValue = ""
                            }
                        ),
                ) {
                    PersonalPlanScreen(it.arguments?.getString("day"))
                }
                composable("$section/friends") { FriendsScreen() }
                composable("$section/account/key") { AccountKeysScreen() }
                composable("$section/information") { InformationScreen() }
                composable("$section/about") { AboutScreen() }
                composable("$section/licenses") { LicensesScreen() }
            }
        }
    }
}
