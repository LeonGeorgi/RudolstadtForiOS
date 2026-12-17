import CryptoKit
import Foundation
import PDFKit
import RudolstadtCore

/// Loads and prepares the same program values consumed by the app.
struct FestivalSourceAdapter: FestivalAdapter {
    let metadata: FestivalMetadata
    var news: NewsService?
    var publicLinks: (any FestivalPublicLinksProviding)?
    let source: any FestivalDataProviding
    let rules: ProgramRules
    let informationPages: [FestivalInformationPage]
    var eventTagPresentation = FestivalEventTagPresentation(
        discoveryOrder: nil, hiddenTimelineNames: [], titleOverrides: [:], introductions: [:])
    var supplementaryPlaces: [FestivalSupplementaryPlace] = []

    private var liveSource: (any RefreshableFestivalDataProviding)? {
        guard metadata.editionKind == .regular else { return nil }
        return source as? any RefreshableFestivalDataProviding
    }

    var canRefresh: Bool { liveSource != nil }

    func loadInitialCachedProgram() throws -> FestivalData? {
        try cachedProgram(.convertedOnly)
    }

    func loadCachedProgram() async throws -> FestivalData? {
        try Task.checkCancellation()
        return try cachedProgram(.allowConversion)
    }

    private func cachedProgram(_ mode: FestivalCacheRead) throws -> FestivalData? {
        guard let liveSource else { return nil }
        switch liveSource.loadCachedData(mode) {
        case .loaded(let data): return try prepare(data, source: .cache, updatedAt: data.cachedAt)
        case .stale(let data): return try prepare(data, source: .staleCache, updatedAt: data.cachedAt)
        case .notFound: return nil
        case .unparsable:
            if mode == .convertedOnly { return nil }
            throw FestivalLoadingError.invalidSnapshot
        }
    }

    func loadBundledProgram() async throws -> FestivalData? {
        try Task.checkCancellation()
        let origin: FestivalDataSource
        switch metadata.editionKind {
        case .archive: origin = .bundledArchive
        case .experimental: origin = .bundledExperiment
        default: origin = .bundledBackup
        }
        return try bundledProgram(origin: origin)
    }

    func loadScreenshotProgram(at date: Date) throws -> FestivalData? {
        try bundledProgram(origin: .screenshot, updatedAt: date)
    }

    private func bundledProgram(origin: FestivalDataSource, updatedAt: Date? = nil) throws -> FestivalData? {
        switch source.loadBundledData() {
        case .loaded(let data), .stale(let data):
            return try prepare(data, source: origin, updatedAt: updatedAt)
        case .notFound: return nil
        case .unparsable: throw FestivalLoadingError.invalidSnapshot
        }
    }

    func refresh() async throws -> FestivalData {
        guard let liveSource else { throw FestivalLoadingError.unavailable }
        let data = try await liveSource.refresh()
        try Task.checkCancellation()
        return try prepare(data, source: .remote, updatedAt: .now)
    }

    func deleteCache() async throws {
        if let liveSource, await !liveSource.deleteCache() {
            throw FestivalLoadingError.cacheDeletionFailed
        }
    }

    func prepare(
        _ input: FestivalProgramInput, source dataSource: FestivalDataSource,
        updatedAt: Date? = nil
    ) throws -> FestivalData {
        guard input.identity == nil || input.identity == metadata.identity else {
            throw FestivalLoadingError.wrongIdentity
        }
        if let expectedYear = Int(metadata.identity.editionID), Int(input.program.year) != expectedYear {
            throw FestivalLoadingError.wrongIdentity
        }
        let artists = ArtistResources(
            similarities: input.artistSimilarities?.coreCatalog(for: Int(input.program.year)),
            musicLinks: liveSource?.loadArtistLinks() ?? [:],
            taxonomy: source.loadBrowseTaxonomy().map { $0.group() },
            normalizeLinkKey: normalizeArtistLinkKey,
            resolveURL: { value, requiresScheme in
                guard let url = URL(string: value), !requiresScheme.boolValue || url.scheme != nil else { return nil }
                return url.absoluteString
            })
        let places = PlaceResources(
            matrix: input.walkingDistanceMatrix, supplementaryPlaces: supplementaryPlaces,
            planCategories: FestivalPlanCategory.allCases.map { category in
                MapCategory(id: category.rawValue,
                    title: bilingual(
                        String(localized: String.LocalizationValue(category.localizationKey), locale: Locale(identifier: "de")),
                        String(localized: String.LocalizationValue(category.localizationKey), locale: Locale(identifier: "en"))),
                    systemImageName: category.symbolName,
                    tintHex: category == .stage ? nil : "#007AFF",
                    darkTintHex: category == .stage ? nil : "#0A84FF")
            })
        let prepared = try ProgramPreparation.shared.prepare(
            input: input.program, rules: rules, artistResources: artists,
            placeResources: places, tagPolicy: eventTagPresentation)
        let coordinates = Dictionary(uniqueKeysWithValues: prepared.locations.coordinates.map {
                (FestivalPlaceID(coreID: $0.placeKey), $0.coordinate.native)
            })
        let categories = prepared.locations.mapCategories
        let assignments = Dictionary(
            uniqueKeysWithValues: prepared.locations.mapAssignments.map {
                (FestivalPlaceID(coreID: $0.key), $0.value)
            })
        var maps = [FestivalMap]()
        if !coordinates.isEmpty {
            maps.append(
                FestivalMap(
                    id: "geographic", title: bilingual("Karte", "Map"),
                    content: .geographic(coordinates: coordinates)))
        }
        var sitePlan: FeatureAvailability<SitePlanDocument> = .unsupported
        if let plan = input.program.sitePlan {
            let sourceURL = URL(string: plan.sourceURL)
            do {
                guard let url = plan.resourceURL(), let document = PDFDocument(url: url),
                    let page = document.page(at: 0)
                else { throw FestivalLoadingError.unavailable }
                let bounds = page.bounds(for: .mediaBox)
                let bytes = try Data(contentsOf: url)
                let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
                guard hash == plan.sourceSHA256 else { throw FestivalLoadingError.invalidSnapshot }
                let positions = Dictionary(
                    uniqueKeysWithValues: plan.locations.compactMap {
                        place -> (FestivalPlaceID, NormalizedMapPoint)? in
                        guard let point = place.point else { return nil }
                        let id = place.stageID.map { FestivalPlaceID.numeric($0.intValue) } ?? .text(place.id)
                        return (id, point)
                    })
                let title = bilingual("Geländeplan", "Site plan")
                var artwork = FestivalMapArtwork(
                    localFileURL: url, sourceURL: sourceURL, format: .pdf(pageIndex: 0),
                    logicalSize: MapCanvasSize(width: bounds.width, height: bounds.height),
                    sha256: hash)
                if let background = plan.background {
                    guard let backgroundURL = background.resourceURL() else {
                        throw FestivalLoadingError.unavailable
                    }
                    let backgroundBytes = try Data(contentsOf: backgroundURL)
                    let backgroundHash = SHA256.hash(data: backgroundBytes).map {
                        String(format: "%02x", $0)
                    }.joined()
                    guard backgroundHash == background.sha256 else {
                        throw FestivalLoadingError.invalidSnapshot
                    }
                    artwork = FestivalMapArtwork(
                        localFileURL: backgroundURL, sourceURL: sourceURL,
                        format: .rasterImage,
                        logicalSize: MapCanvasSize(
                            width: background.width, height: background.height),
                        sha256: backgroundHash)
                }
                maps.append(
                    FestivalMap(
                        id: "site-plan", title: title,
                        content: .illustrated(artwork: artwork, positions: positions)))
                sitePlan = .available(
                    SitePlanDocument(title: title, localFileURL: url, sourceURL: sourceURL))
            } catch { sitePlan = .unavailable(.loadFailed(error)) }
        }
        let features = FestivalFeatures(
            prepared: prepared, information: informationPages,
            eventDetails: prepared.program.eventDetails.map { .available($0) } ?? input.eventDetails,
            map: maps.first.map {
                .available(
                    FestivalMapCatalog(
                        maps: maps, defaultMapID: $0.id, categories: categories,
                        assignments: assignments))
            } ?? .unsupported,
            sitePlan: sitePlan)
        return FestivalData(
            program: prepared.program, artistSimilarities: input.artistSimilarities,
            walkingDistanceMatrix: input.walkingDistanceMatrix,
            days: prepared.days.map { OccurrenceDay(date: $0, titles: nil) },
            provenance: FestivalDataProvenance(
                source: dataSource, dataUpdatedAt: updatedAt,
                refreshCheckedAt: dataSource == .remote ? updatedAt : nil,
                omittedRecordCount: Int(input.program.omittedRecordCount)),
            features: features, metadata: metadata)
    }
}

typealias FestivalSupplementaryPlace = ProgramSupplementaryPlace
extension ProgramSupplementaryPlace: @unchecked @retroactive Sendable {}
