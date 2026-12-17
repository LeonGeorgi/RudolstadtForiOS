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

class DiscoveryViewModel : StateCell<DiscoveryState>(DiscoveryState()) {

    fun selectGroups(value: Map<String, String>) {
        setState(current.copy(groups = value.toMap()))
    }

    fun search(value: String) {
        setState(current.copy(search = value))
    }

    fun favoritesOnly(value: Boolean) {
        setState(current.copy(favoritesOnly = value))
    }

    fun clearFilters() {
        setState(current.copy(groups = emptyMap()))
    }
}
