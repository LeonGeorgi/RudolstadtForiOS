import SwiftUI

/// Playback is owned by the caller; drawing, styling and loading behavior are shared.
struct AudioPreviewButton: View {
    let isPlaying: Bool
    let isLoading: Bool
    let progress: Double
    let label: Text
    let value: Text
    let action: () -> Void

    @Environment(\.festivalAccentColor) private var accentColor

    var body: some View {
        Button(action: action) {
            AudioPreviewControlLabel(isPlaying: isPlaying, isLoading: isLoading,
                                     progress: progress, accentColor: accentColor)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .opacity(isLoading ? 0.72 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}
