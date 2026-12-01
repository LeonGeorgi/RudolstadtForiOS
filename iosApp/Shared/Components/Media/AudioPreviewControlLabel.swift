import SwiftUI

struct AudioPreviewControlLabel: View {
    private enum Layout {
        static let width: CGFloat = 110
        static let height: CGFloat = 50
        static let iconSize: CGFloat = 18
        static let accessibilityIconSize: CGFloat = 22
        static let progressWidth: CGFloat = 48
        static let progressHeight: CGFloat = 5
        static let accessibilityWidth: CGFloat = 140
        static let accessibilityHeight: CGFloat = 60
        static let accessibilityProgressWidth: CGFloat = 64
    }

    let isPlaying: Bool
    let isLoading: Bool
    let progress: Double
    let accentColor: Color
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 12) {
            playbackIcon
                .frame(
                    width: iconSize,
                    height: iconSize
                )

            GeometryReader { proxy in
                Capsule()
                    .fill(.white.opacity(0.28))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(.white)
                            .frame(
                                width: proxy.size.width * progress
                            )
                    }
            }
            .frame(
                width: progressWidth,
                height: Layout.progressHeight
            )
            .accessibilityHidden(true)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .frame(width: buttonWidth, height: buttonHeight)
        .background(accentColor, in: Capsule())
        .contentShape(Capsule())
    }

    private var buttonWidth: CGFloat {
        dynamicTypeSize.isAccessibilitySize
            ? Layout.accessibilityWidth
            : Layout.width
    }

    private var buttonHeight: CGFloat {
        dynamicTypeSize.isAccessibilitySize
            ? Layout.accessibilityHeight
            : Layout.height
    }

    private var progressWidth: CGFloat {
        dynamicTypeSize.isAccessibilitySize
            ? Layout.accessibilityProgressWidth
            : Layout.progressWidth
    }

    private var iconSize: CGFloat {
        dynamicTypeSize.isAccessibilitySize
            ? Layout.accessibilityIconSize
            : Layout.iconSize
    }

    @ViewBuilder
    private var playbackIcon: some View {
        if isLoading {
            ProgressView()
                .controlSize(.small)
                .tint(.white)
        } else {
            Image(
                systemName: isPlaying
                    ? "pause.fill"
                    : "play.fill"
            )
            .font(.system(size: iconSize, weight: .semibold))
        }
    }

}
