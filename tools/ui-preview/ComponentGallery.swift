import SwiftUI

/// Register a fixed-size page using actual component types, with explicit
/// fixture data and appearance shared by the Mac renderer and iOS preview host.
struct ComponentGalleryPage: Identifiable {
    let name: String
    let title: String
    let size: CGSize
    let content: AnyView
    var usesHostingView = false

    var id: String { name }

    func matches(_ selection: String) -> Bool {
        selection == "all" || name == selection || name.hasPrefix(selection + "-")
    }
}

@MainActor
enum ComponentGallery {
    static var pages: [ComponentGalleryPage] {
        var pages: [ComponentGalleryPage] = []
        for dark in [false, true] {
            let appearance = dark ? "dark" : "light"
            let cases = TileFixture.cases(dark: dark)
            let sizes: [(String, String, [CGSize])] = [
                ("standard", "Standard and narrow", [
                    .init(width: 48, height: 62), .init(width: 60, height: 60),
                    .init(width: 60, height: 90), .init(width: 142, height: 26),
                    .init(width: 142, height: 90),
                ]),
                ("extremes", "Flat and narrow", [
                    .init(width: 142, height: 5), .init(width: 48, height: 5),
                    .init(width: 48, height: 12), .init(width: 48, height: 19),
                    .init(width: 142, height: 19), .init(width: 48, height: 26),
                ]),
                ("details", "Detail levels", [
                    .init(width: 64, height: 104), .init(width: 70, height: 148),
                    .init(width: 128, height: 168),
                ]),
            ]
            for (name, title, dimensions) in sizes {
                let sheet = TileSheet(sizes: dimensions, fixtures: cases, dark: dark)
                pages.append(ComponentGalleryPage(
                    name: "schedule-\(name)-\(appearance)", title: "\(title) · \(appearance)",
                    size: CGSize(width: sheet.width, height: sheet.height), content: AnyView(sheet)))
            }
            pages.append(ComponentGalleryPage(
                name: "ratings-\(appearance)", title: "Rating glyphs · \(appearance)",
                size: CGSize(width: 580, height: 360), content: AnyView(RatingGlyphSheet(dark: dark))))
            pages += AppComponentGallery.pages(dark: dark)
            pages += ExtendedComponentGallery.pages(dark: dark)
            pages += FriendRecommendationsGallery.pages(dark: dark)
            pages += ArtistDetailGallery.pages(dark: dark)
            pages += ArtistOverviewGallery.pages(dark: dark)
            pages += StageDetailGallery.pages(dark: dark)
            pages += ScheduleGallery.pages(dark: dark)
            pages += ScheduleTimelineGallery.pages(dark: dark)
            pages += PersonalPlanGallery.pages(dark: dark)
            pages += EventContextGallery.pages(dark: dark)
            pages += LocationGallery.pages(dark: dark)
            pages += NewsGallery.pages(dark: dark)
            pages += FriendsTogetherGallery.pages(dark: dark)
        }
        return pages + TabGallery.pages
    }
}

private struct RatingGlyphSheet: View {
    let dark: Bool
    private let sizes: [CGFloat] = [12, 20, 32]
    private let icons = ["heart.fill", "star.fill"]

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
                Text("Rating")
                ForEach(icons, id: \.self) { icon in
                    ForEach(sizes, id: \.self) { size in
                        Text("\(icon == "heart.fill" ? "♥" : "★") \(Int(size))")
                            .frame(width: 60)
                    }
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
            ForEach(0...4, id: \.self) { rating in
                GridRow {
                    Text(String(rating)).frame(width: 100, alignment: .leading)
                    ForEach(icons, id: \.self) { icon in
                        ForEach(sizes, id: \.self) { size in
                            CompactRatingGlyph(
                                rating: rating, iconName: icon, color: .red,
                                size: size, spread: size / 6, haloColor: .clear)
                                .frame(width: 60, height: 48)
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(width: 580, height: 360, alignment: .topLeading)
        .background(dark ? Color.black : Color.white)
        .environment(\.colorScheme, dark ? .dark : .light)
        .environment(\.dynamicTypeSize, .large)
    }
}
