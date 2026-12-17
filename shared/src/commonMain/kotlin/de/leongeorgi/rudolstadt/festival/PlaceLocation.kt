package de.leongeorgi.rudolstadt.festival

import kotlin.math.*
import kotlinx.serialization.Serializable

@Serializable
data class PlaceLocation(val id: String, val latitude: Double, val longitude: Double) {
    val hasCoordinates
        get() =
            latitude.isFinite() &&
                longitude.isFinite() &&
                latitude in -90.0..90.0 &&
                longitude in -180.0..180.0 &&
                (latitude != 0.0 || longitude != 0.0)

    fun airDistance(other: PlaceLocation): Double? {
        if (!hasCoordinates || !other.hasCoordinates) return null
        val lat1 = latitude * PI / 180
        val lat2 = other.latitude * PI / 180
        val dLat = (other.latitude - latitude) * PI / 180
        val dLon = (other.longitude - longitude) * PI / 180
        val h = sin(dLat / 2).pow(2) + cos(lat1) * cos(lat2) * sin(dLon / 2).pow(2)
        return 6_371_000 * 2 * atan2(sqrt(h), sqrt(maxOf(0.0, 1 - h)))
    }
}
