import SwiftUI

/// The saved-event label; policy, confirmation and actions stay with its button.
struct EventSavedControlLabel: View {
    let isSaved: Bool
    var symbolAlignment: Alignment = .center
    var foregroundColor: Color = .primary
    var animatesChanges = false

    private var symbol: Image { Image(systemName: isSaved ? "bookmark.fill" : "bookmark") }

    @ViewBuilder
    private var animatedSymbol: some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            symbol.contentTransition(.symbolEffect(.replace))
        } else {
            symbol
        }
    }

    @ViewBuilder
    var body: some View {
        if animatesChanges {
            animatedSymbol
                .animation(.default, value: isSaved)
                .foregroundStyle(foregroundColor)
                .frame(width: 44, height: 44, alignment: symbolAlignment)
                .contentShape(Rectangle())
        } else {
            symbol
                .foregroundStyle(foregroundColor)
                .frame(width: 44, height: 44, alignment: symbolAlignment)
        }
    }
}
