import SwiftUI

struct TabPreviewFixture: Identifiable {
    let id: String
    let title: String
    let width: CGFloat
    let height: CGFloat
    let dark: Bool
    var largeText = false

    var size: CGSize { CGSize(width: width, height: height) }
    static let cases: [Self] = [
        .init(id: "tabs-standard-light", title: "390 pt · Standard", width: 390, height: 132, dark: false),
        .init(id: "tabs-standard-dark", title: "390 pt · Dark", width: 390, height: 132, dark: true),
        .init(id: "tabs-narrow-light", title: "320 pt · Narrow", width: 320, height: 132, dark: false),
        .init(id: "tabs-accessibility-light", title: "390 pt · Large text", width: 390, height: 200, dark: false, largeText: true),
    ]
}

struct TabPreviewContent: View {
    let fixture: TabPreviewFixture
    @State private var selectedDay = "fr"
    @Environment(\.festivalAccentColor) private var accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(fixture.title).font(.headline).padding(.horizontal, 16)
            StageDayPicker(days: [
                .init(id: "do", label: "Do"), .init(id: "fr", label: "Fr"),
                .init(id: "sa", label: "Sa"), .init(id: "so", label: "So"),
            ], selectedDay: $selectedDay, pickerLabel: Text("Datum"))
            .padding(.horizontal, 16)
            Spacer(minLength: 0)
        }
        .padding(.top, 16)
        .frame(width: fixture.width, height: fixture.height, alignment: .topLeading)
        .environment(\.colorScheme, fixture.dark ? .dark : .light)
        .environment(\.dynamicTypeSize, fixture.largeText ? .accessibility2 : .large)
        .environment(\.locale, Locale(identifier: "de_DE"))
        .tint(accentColor)
    }
}

@MainActor
enum TabGallery {
    static var pages: [ComponentGalleryPage] {
        TabPreviewFixture.cases.map { fixture in
            ComponentGalleryPage(name: fixture.id, title: "Day selector · " + fixture.title,
                size: fixture.size, content: AnyView(TabPreviewContent(fixture: fixture)),
                usesHostingView: true)
        }
    }
}
