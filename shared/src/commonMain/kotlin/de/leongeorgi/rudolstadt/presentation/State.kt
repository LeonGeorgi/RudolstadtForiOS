package de.leongeorgi.rudolstadt.presentation

enum class LoadPhase {
    LOADING,
    READY,
    FAILED,
}

data class AppFailure(val reason: String, val owner: String, val httpStatus: Int? = null)
