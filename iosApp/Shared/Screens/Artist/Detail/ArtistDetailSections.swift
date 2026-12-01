import SwiftUI

struct ArtistDetailSectionHeader: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        ArtistDetailSectionLabel(title: Text(title))
    }
}

struct ArtistDetailContentBlock<Content: View>: View {
    let content: () -> Content

    @Environment(\.artistDetailTheme) private var theme

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.contentSurface,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }
}
