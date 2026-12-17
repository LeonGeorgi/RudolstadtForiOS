import SwiftUI

struct TileFixture: Identifiable {
    let id: Int
    let label: String
    let artistName: String
    let category: Int
    let isSaved: Bool
    let hasTag: Bool
    let rating: Int
    let friendCount: Int
    let dark: Bool

    var iconName: String? { rating < 0 ? "questionmark.circle.fill" : nil }
    var friendBadges: [ProfileBadgeData] {
        let badges = [
            ProfileBadgeData(displayName: "Mara", initials: "MA", fillColor: .pink),
            ProfileBadgeData(displayName: "Yuna", initials: "YU", fillColor: .blue),
            ProfileBadgeData(displayName: "Sam", initials: "SA", fillColor: .teal),
        ]
        return Array(badges.prefix(friendCount))
    }
    var timeText: String { "17:00" }
    var tagText: String? { hasTag ? "Workshop" : nil }
    var originText: String? { "🇩🇪 Deutschland" }
    var tagsText: String? { "Folk • Tanz • Entdecken" }
    var summaryText: String? { "Musik zum Zuhören und Tanzen. Neue Klänge, Geschichten und Begegnungen." }
    var backgroundColor: Color {
        let p = fixturePalette[category * 4 + (dark ? 2 : 0) + (isSaved ? 1 : 0)]
        return Color(.sRGB, red: p[0], green: p[1], blue: p[2])
            .opacity(isSaved ? 1 : dark ? 0.88 : 0.4)
    }
    var foregroundColor: Color { isSaved ? (dark ? .black : .white) : .primary.opacity(dark ? 0.9 : 1) }
    var secondaryForegroundColor: Color { isSaved ? foregroundColor : .secondary }
    var metadataColor: Color { foregroundColor.opacity(isSaved ? 0.82 : dark ? 0.78 : 0.68) }
    var tertiaryColor: Color { metadataColor.opacity(0.9) }

    var tileData: ScheduleEventTileData {
        tileData(at: timeText)
    }

    func tileData(at time: String) -> ScheduleEventTileData {
        ScheduleEventTileData(
            artistName: artistName, timeText: time, tagText: tagText,
            originText: originText, tagsText: tagsText, summaryText: summaryText,
            backgroundColor: backgroundColor, foregroundColor: foregroundColor,
            secondaryForegroundColor: secondaryForegroundColor, metadataColor: metadataColor,
            tertiaryColor: tertiaryColor, isSaved: isSaved, rating: rating, ratingIconName: iconName,
            friendBadges: friendBadges)
    }

    static func cases(dark: Bool) -> [TileFixture] {
        let data: [(String,String,Int,Bool,Bool,Int,Int)] = [
            ("No status", "KaLeMeTe", 0, false, false, 0, 0),
            ("Saved · tag · ♥ · friend", "La Vespa Cougourdon Ourchestra", 0, true, true, 1, 1),
            ("Tag · ♥♥", "Thüringer Folkloretanzensemble", 1, false, true, 2, 0),
            ("Saved · 2 friends", "Thüringer Folkloretanzensemble", 1, true, false, 0, 2),
            ("1 friend", "Makatumbe", 2, false, false, 0, 1),
            ("Saved · tag · ♥♥♥ · 2 friends", "Marla Moya", 2, true, true, 3, 2),
            ("Tag only", "Songwriting im Gespräch", 3, false, true, 0, 0),
            ("Saved · negative · friend", "Skizzen einer Reise", 3, true, false, -1, 1)
        ]
        return data.enumerated().map { index, d in
            TileFixture(id:index,label:d.0,artistName:d.1,category:d.2,isSaved:d.3,hasTag:d.4,rating:d.5,friendCount:d.6,dark:dark)
        }
    }
}

struct TileSheet: View {
    let sizes: [CGSize]
    let fixtures: [TileFixture]
    let dark: Bool
    var rowHeight: CGFloat { max(48, sizes.map(\.height).max() ?? 48) }
    var width: CGFloat { 142 + sizes.reduce(0) { $0 + $1.width + 12 } }
    var height: CGFloat { 64 + CGFloat(fixtures.count) * (rowHeight + 12) }

    var body: some View {
        Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                Text("State").frame(width: 110, alignment: .leading)
                ForEach(sizes.indices, id: \.self) { index in
                    Text("\(Int(sizes[index].width)) × \(Int(sizes[index].height))")
                        .frame(width: sizes[index].width, alignment: .leading)
                }
            }
            .font(.system(size: 10).monospacedDigit())
            .foregroundStyle(.secondary)
            ForEach(fixtures) { fixture in
                GridRow {
                    Text(fixture.label)
                        .font(.system(size: 10))
                        .frame(width: 110, height: rowHeight, alignment: .topLeading)
                    ForEach(sizes.indices, id: \.self) { index in
                        ScheduleEventTile(width: sizes[index].width, height: sizes[index].height, data: fixture.tileData)
                            .frame(width: sizes[index].width, height: rowHeight, alignment: .topLeading)
                    }
                }
            }
        }
        .padding(16)
        .frame(width: width, height: height, alignment: .topLeading)
        .background(dark ? Color.black : Color.white)
        .environment(\.colorScheme, dark ? .dark : .light)
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.dynamicTypeSize, .large)
    }
}

// Fixed example colors, exported from the app palette. No domain/framework startup.
private let fixturePalette: [[Double]] = [
    [0.958518546688, 0.777596224978, 0.827305246664],
    [0.655557983115, 0.25661605746, 0.404228148267],
    [0.263607960694, 0.151650664119, 0.186354826251],
    [0.841450965942, 0.672790338424, 0.719415888515],
    [0.921950919815, 0.826151782883, 0.567683112205],
    [0.489360737579, 0.408364241573, 0.177254813442],
    [0.215047277814, 0.187950851009, 0.11476522828],
    [0.779493744009, 0.721711748601, 0.566868412898],
    [0.565782279668, 0.910754719473, 0.84197876867],
    [0.19844080066, 0.47147734313, 0.423303483749],
    [0.121791587877, 0.210171999493, 0.19225379487],
    [0.580798642097, 0.771292399621, 0.729938818609],
    [0.786145763807, 0.830890011545, 0.957332330344],
    [0.300856504177, 0.389168604661, 0.719690178186],
    [0.154477239716, 0.185474069108, 0.282175160707],
    [0.6786611678, 0.722421680219, 0.846735109475]
]
