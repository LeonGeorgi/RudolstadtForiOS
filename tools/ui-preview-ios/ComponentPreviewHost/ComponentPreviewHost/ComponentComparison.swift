import SwiftUI

/// Each column keeps the fixture's point size; the shared canvas scrolls in both axes.
struct ComponentComparison: View {
    let examples: [BrowserExample]
    let dark: Bool
    private let headerHeight: CGFloat = 88
    private let spacing: CGFloat = 12

    private var canvasHeight: CGFloat {
        (examples.map { $0.page(dark: dark).size.height }.max() ?? 0) + headerHeight + spacing
    }

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            LazyHStack(alignment: .top, spacing: 24) {
                ForEach(examples) { example in
                    let page = example.page(dark: dark)
                    VStack(alignment: .leading, spacing: spacing) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(example.title).font(.headline).lineLimit(2)
                            if page.name.hasPrefix("artist-overview") {
                                Text("Content comparison · Full screen in Single").font(.caption2).foregroundStyle(.secondary)
                            }
                            Text("\(Int(page.size.width)) × \(Int(page.size.height)) pt · \(page.name.hasSuffix("-dark") ? "Dark" : "Light")")
                                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        .frame(width: page.size.width, height: headerHeight, alignment: .topLeading)
                        page.content
                            .environment(\.galleryShowsNavigation, false)
                            .frame(width: page.size.width, height: page.size.height)
                            .background(page.name.hasSuffix("-dark") ? Color.black : .white)
                            .id(page.name)
                    }
                }
            }
            .frame(height: canvasHeight, alignment: .topLeading)
            .padding(24)
        }
    }
}
