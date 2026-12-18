import Foundation
import RudolstadtCore

/// The only registration point for bundled festival integrations.
enum FestivalRegistry {
    static let legacyProfileNamespaces = [
        FestivalIdentity(festivalID: "ludwigsburg", editionID: "2026"): "ludwigsburg-2026"
    ]

    @MainActor static func makeProfileStore(metadata: FestivalMetadata, defaults: UserDefaults)
        -> FestivalProfileStore
    {
        let isRudolstadt = metadata.identity.festivalID == FestivalEdition.current.identity.festivalID
        if metadata.identity == FestivalEdition.current.identity
            || (isRudolstadt && metadata.editionKind == .archive)
        {
            return FestivalProfileStore(
                userDefaults: defaults,
                archiveFestivalYear: metadata.editionKind == .archive
                    ? Int(metadata.identity.editionID) : nil, userDataPolicy: metadata.userDataPolicy)
        }
        let policy = metadata.userDataPolicy
        return FestivalProfileStore(
            cloudSyncEnabled: false,
            persistence: UserDefaultsFestivalProfilePersistence(
                userDefaults: defaults, festivalYear: Int(metadata.identity.editionID) ?? 0,
                isReadOnly: policy.savedEvents != .editable && policy.artistRatings != .editable
                    && policy.artistNotes != .editable,
                namespace: profileNamespace(for: metadata.identity, defaults: defaults)),
            userDataPolicy: policy)
    }

    private static func profileNamespace(for identity: FestivalIdentity, defaults: UserDefaults) -> String {
        let canonical = identity.storageKey
        let keys = defaults.dictionaryRepresentation().keys
        if keys.contains(where: { $0.hasPrefix("festival/" + canonical + "/") }) { return canonical }
        if let legacy = FestivalRegistry.legacyProfileNamespaces[identity],
            keys.contains(where: { $0.hasPrefix("festival/" + legacy + "/") })
        {
            return legacy
        }
        return canonical
    }

    static let catalog: FestivalCatalog = {
        let current = rudolstadt(
            year: FestivalConfiguration.year,
            source: RudolstadtFestivalDataProvider(cache: DataLoader.festivalCache()), archive: false)
        let archiveYears = FestivalDefinitions.shared.archiveYears.map(\.intValue)
        let archives = archiveYears.map {
            rudolstadt(year: $0, source: RudolstadtArchiveDataProvider(year: $0), archive: true)
        }
        var editions = [current] + archives + [FestivalEdition.ludwigsburg2026]
        #if DEBUG
        editions.append(FantasyFestivalDataProvider.makeEdition())
        #endif
        do {
            return try FestivalCatalog(editions: editions, defaultIdentity: current.identity)
        } catch { preconditionFailure("Invalid festival registration: \(error)") }
    }()

    static func rudolstadt(
        year: Int, source: any FestivalDataProviding, archive: Bool,
        includesSupplementaryInformation: Bool = true
    ) -> FestivalEdition {
        let definition = FestivalDefinitions.shared.rudolstadt(year: Int32(year), archive: archive)
        let includeExtras = !archive && includesSupplementaryInformation
        return FestivalEdition(
            metadata: definition, publicLinks: RudolstadtPublicLinks(year: year), source: source,
            informationPages: includeExtras ? RudolstadtContent.shared.information(localize: localized) : [],
            eventTagPresentation: RudolstadtContent.shared.eventTags(),
            supplementaryPlaces: includeExtras
                ? RudolstadtContent.shared.parking(localize: localized, symbol: "parkingsign.circle") : [])
    }

    private static func localized(_ key: String, _ language: String) -> String {
        String(localized: String.LocalizationValue(key), locale: Locale(identifier: language))
    }
}

struct RudolstadtPublicLinks: Sendable {
    let year: Int
    func url(for destination: FestivalDestination) -> URL? {
        if case .artist(let id, let eventID) = destination {
            return ArtistShareLink(year: year, artistID: id, eventID: eventID).url
        }
        return nil
    }
    func destination(for url: URL) -> FestivalDestination? {
        guard let link = ArtistShareLink(url: url), link.year == year else { return nil }
        return .artist(link.artistID, highlightedEventID: link.eventID)
    }
}

extension FestivalEdition {
    static let current = FestivalRegistry.catalog.defaultEdition
    static let ludwigsburg2026 = FestivalEdition(
        metadata: FestivalDefinitions.shared.ludwigsburg, source: LudwigsburgFestivalDataProvider(),
        informationPages: [])

    init?(id: String) {
        let matches = Self.availableEditions.filter { $0.id == id || $0.legacySelectionID == id }
        guard matches.count == 1, let value = matches.first else { return nil }
        self = value
    }
    init?(year: Int) {
        // Legacy selection stored only a year; it always referred to Rudolstadt.
        guard
            let value = Self.availableEditions.first(where: {
                $0.identity.festivalID == Self.current.identity.festivalID && $0.year == year
            })
        else { return nil }
        self = value
    }

    var usesLiveServices: Bool { self == .current }
    var supportsFirebaseFriends: Bool {
        usesLiveServices || (identity.festivalID == Self.current.identity.festivalID && isArchive)
    }
}
