import SwiftUI

struct FilterToolbarIcon: View {
    @Environment(\.festivalAccentColor) private var festivalAccentColor
    let isActive: Bool

    var body: some View {
        if isActive {
            ZStack {
                Circle().fill(festivalAccentColor).frame(width: 26, height: 26)
                Image(systemName: "line.3.horizontal.decrease").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
        } else {
            Image(systemName: "line.3.horizontal.decrease.circle").foregroundStyle(.primary)
        }
    }
}
