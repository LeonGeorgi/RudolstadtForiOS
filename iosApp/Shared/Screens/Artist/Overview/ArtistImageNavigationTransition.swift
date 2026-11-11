import SwiftUI

struct ArtistImageTransition: Hashable {
    let id: Int
    let namespace: Namespace.ID
}

extension View {
    @ViewBuilder
    func artistImageTransitionSource(_ transition: ArtistImageTransition?) -> some View {
        if let transition, #available(iOS 18.0, macOS 15.0, *) {
            self.matchedTransitionSource(id: transition.id, in: transition.namespace)
        } else {
            self
        }
    }

    @ViewBuilder
    func artistImageNavigationTransition(_ transition: ArtistImageTransition?) -> some View {
        if let transition, #available(iOS 18.0, macOS 15.0, *) {
            self.navigationTransition(.zoom(sourceID: transition.id, in: transition.namespace))
        } else {
            self
        }
    }
}
