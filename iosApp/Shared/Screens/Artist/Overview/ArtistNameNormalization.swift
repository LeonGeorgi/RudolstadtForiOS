import Foundation
import RudolstadtCore

func normalizedArtistName(_ name: String, locale: Locale = .current) -> String {
    name.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: locale)
}

struct ArtistOverviewIndex {
    private let index: ProgramArtistIndex

    init(_ artists: [Artist], locale: Locale = .current) {
        index = ProgramArtistIndex(artists: artists, fold: { normalizedArtistName($0, locale: locale) })
    }

    func matching(
        favoritesOnly: Bool, ratings: [KotlinLong: KotlinInt], searchTerm: String = "",
        selectedGroups: [String: String] = [:], locale: Locale = .current
    ) -> [Artist] {
        index.matching(
            favoritesOnly: favoritesOnly, ratings: ratings,
            search: normalize(string: searchTerm, locale: locale), groups: selectedGroups,
            collation: KotlinCore.unicodeCollation)
    }
}

@MainActor final class ArtistOverviewIndexCache {
    private var cached: (program: FestivalProgram, locale: Locale, index: ArtistOverviewIndex)?

    func index(for data: FestivalData, locale: Locale) -> ArtistOverviewIndex {
        if let cached, cached.locale == locale, cached.program === data.coreProgram {
            return cached.index
        }
        let index = ArtistOverviewIndex(data.artists, locale: locale)
        cached = (data.coreProgram, locale, index)
        return index
    }
}
