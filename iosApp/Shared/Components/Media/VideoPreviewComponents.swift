import SwiftUI

struct VideoPreviewFrame<Content: View>: View {
    let backgroundColor: Color
    let borderColor: Color
    var cornerRadius: CGFloat = 14
    @ViewBuilder let content: () -> Content

    var body: some View {
        Color.clear
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .overlay {
                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }

}

struct VideoPreviewLabel<Thumbnail: View>: View {
    let title: Text
    @ViewBuilder let thumbnail: () -> Thumbnail

    var body: some View {
        ZStack {
            thumbnail()

            Color.black.opacity(0.16)

            Label {
                title
            } icon: {
                Image(systemName: "play.fill")
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                Color.black.opacity(0.72),
                in: Capsule(style: .continuous)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }
}

struct VideoPreviewPlaceholder: View {
    let backgroundColor: Color

    var body: some View {
        backgroundColor
            .overlay {
                Image(systemName: "video")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
    }
}

struct VideoUnavailableContent: View {
    let message: Text
    let actionLabel: Text
    let openExternal: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "play.slash")
                .font(.title2)
                .foregroundStyle(.secondary)

            message
                .font(.subheadline)
                .multilineTextAlignment(.center)

            Button(action: openExternal) { actionLabel }
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
