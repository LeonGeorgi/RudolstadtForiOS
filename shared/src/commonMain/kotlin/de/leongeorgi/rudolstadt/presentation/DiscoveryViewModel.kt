package de.leongeorgi.rudolstadt.presentation

import de.leongeorgi.rudolstadt.state.StateCell

data class DiscoveryState(
    val groups: Map<String, String> = emptyMap(),
    val search: String = "",
    val favoritesOnly: Boolean = false,
) {
    val hasActiveFilters
        get() = groups.isNotEmpty()
}

class DiscoveryViewModel {
    private val cell = StateCell(DiscoveryState())
    val state
        get() = cell.flow

    val current
        get() = cell.current

    fun observe(observer: (DiscoveryState) -> Unit) = cell.observe(observer)

    fun selectGroups(value: Map<String, String>) {
        cell.set(current.copy(groups = value.toMap()))
    }

    fun search(value: String) {
        cell.set(current.copy(search = value))
    }

    fun favoritesOnly(value: Boolean) {
        cell.set(current.copy(favoritesOnly = value))
    }

    fun clearFilters() {
        cell.set(current.copy(groups = emptyMap()))
    }
}
