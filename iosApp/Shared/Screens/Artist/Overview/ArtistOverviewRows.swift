import SwiftUI

/// App-only bridge for images, per-row profile observation and native navigation.
struct ArtistOverviewRows {
    let artists: [Artist]
    let locale: Locale
    let imageTransitionNamespace: Namespace.ID

    var entries: [ArtistOverviewItemData] {
        artists.map { .init(id: $0.id, title: $0.formattedName,
            subtitle: localizedArtistCountryDescription(rawValue: $0.countries, countryCodes: $0.countryCodes, locale: locale)) }
    }

    // Keep lookup work out of lazy row creation. Identity remains the festival artist ID.
    var byID: [Int: Artist] { Dictionary(uniqueKeysWithValues: artists.map { ($0.id, $0) }) }

    func transition(id: Int, grid: Bool) -> ArtistImageTransition? {
        grid ? ArtistImageTransition(id: id, namespace: imageTransitionNamespace) : nil
    }

    func link<Label: View>(id: Int, grid: Bool, label: Label) -> some View {
        NavigationLink(value: AppNavigationRoute.artist(id: id, highlightedEventId: nil,
            imageTransition: transition(id: id, grid: grid))) { label }
    }
}
