import Foundation
import RudolstadtCore

struct FestivalIdentity: Hashable, Codable, Sendable {
    let festivalID: String
    let editionID: String

    var storageKey: String {
        let allowed = CharacterSet.alphanumerics
        return (festivalID.addingPercentEncoding(withAllowedCharacters: allowed) ?? festivalID)
            + "/" + (editionID.addingPercentEncoding(withAllowedCharacters: allowed) ?? editionID)
    }
}

typealias LocalizedText = [String: String]

struct FestivalCatalog: Sendable {
    let adapters: [any FestivalAdapter]
    let defaultIdentity: FestivalIdentity

    init(adapters: [any FestivalAdapter], defaultIdentity: FestivalIdentity) throws {
        let identities = adapters.map { $0.metadata.identity }
        guard !adapters.isEmpty, Set(identities).count == identities.count,
            identities.contains(defaultIdentity),
              identities.allSatisfy({ !$0.festivalID.isEmpty && !$0.editionID.isEmpty }) else {
            throw FestivalCatalogError.invalidRegistration
        }
        self.adapters = adapters
        self.defaultIdentity = defaultIdentity
    }

    var festivals: [FestivalMetadata] {
        adapters.map { $0.metadata }
    }

    func adapter(for identity: FestivalIdentity) -> (any FestivalAdapter)? {
        adapters.first { $0.metadata.identity == identity }
    }
}

typealias FestivalDay = OccurrenceDay
extension OccurrenceDay: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { date.id }

    var interval: DateInterval {
        DateInterval(start: Date(timeIntervalSince1970: date.start), end: Date(timeIntervalSince1970: date.end))
    }
}

public enum FestivalPlaceID: Hashable, Codable, Sendable, Comparable, ExpressibleByIntegerLiteral, CustomStringConvertible {
    case numeric(Int)
    case text(String)

    public init(integerLiteral value: Int) { self = .numeric(value) }

    var numericValue: Int? {
        if case .numeric(let value) = self { return value }
        return nil
    }

    public var description: String {
        switch self {
        case .numeric(let value): return String(value)
        case .text(let value): return value
        }
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case let (.numeric(a), .numeric(b)): return a < b
        case (.numeric, .text): return true
        case (.text, .numeric): return false
        case let (.text(a), .text(b)): return a < b
        }
    }
}

enum FestivalDataSource: Equatable, Sendable {
    case remote
    case cache
    case staleCache
    case bundledBackup
    case bundledArchive
    case bundledExperiment
    case preview
    case screenshot
}

struct FestivalDataProvenance: Equatable, Sendable {
    let source: FestivalDataSource
    let dataUpdatedAt: Date?
    let refreshCheckedAt: Date?
    var omittedRecordCount: Int = 0
}

enum FestivalLoadingStrategy: Equatable, Sendable {
    case refreshable
    case bundledOnly
}

protocol FestivalAdapter: Sendable {
    var metadata: FestivalMetadata { get }
    var services: FestivalServices { get }
    var loadingStrategy: FestivalLoadingStrategy { get }

    func loadCachedProgram() async throws -> FestivalData?
    /// Restores only an already converted cache, before the first UI frame.
    func loadInitialCachedProgram() throws -> FestivalData?
    func loadScreenshotProgram(at date: Date) throws -> FestivalData?
    func loadBundledProgram() async throws -> FestivalData?
    func refresh() async throws -> FestivalData
    func deleteCache() async throws
}

extension FestivalAdapter {
    func loadInitialCachedProgram() throws -> FestivalData? { nil }
    func loadScreenshotProgram(at date: Date) throws -> FestivalData? { nil }
}

struct FestivalFeatures: Sendable {
    var prepared: PreparedProgram?
    var information: [FestivalInformationPage] = []
    var eventDetails: FeatureAvailability<EventDetailsFeature> = .unsupported
    var map: FeatureAvailability<FestivalMapCatalog> = .unsupported
    var sitePlan: FeatureAvailability<SitePlanDocument> = .unsupported

    var groupings: [ArtistGrouping] { prepared?.groupings ?? [] }
    var hasSummaries: Bool { prepared?.hasSummaries == true }
    var planning: ProgramDistanceCatalog? { prepared?.planning }

    func links(for place: Stage) -> [FestivalLink] {
        (prepared?.locations.links[place.placeKey] ?? []).compactMap(\.native)
    }
}

enum FeatureAvailability<Value: Sendable>: Sendable {
    case unsupported
    case available(Value)
    case unavailable(FeatureIssue)
}

enum FeatureIssue: Sendable {
    case missingData
    case invalidData
    case loadFailed(any Error)
}

enum FestivalLinkOpeningMode: Equatable, Sendable {
    case externalBrowser
    case inAppBrowser
}

struct FestivalLink: Identifiable, Sendable {
    typealias ID = String

    let id: ID
    let title: LocalizedText
    let destination: URL
    let openingMode: FestivalLinkOpeningMode
}

enum FestivalInformationContent: Sendable {
    case article(FestivalContent)
    case webPage(URL)
}

struct FestivalInformationPage: Identifiable, Sendable {
    typealias ID = String

    let id: ID
    let title: LocalizedText
    let content: FestivalInformationContent
    let systemImageName: String?
    let links: [FestivalLink]
    let relatedPlaceIDs: [FestivalPlaceID]
    let sourceURL: URL?
    let updatedAt: Date?
}

struct FestivalCoordinate: Codable, Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let isApproximate: Bool
    let sourceURL: URL?
}

typealias NormalizedMapPoint = MapPoint
extension MapPoint: @unchecked @retroactive Sendable {}

struct MapCanvasSize: Sendable {
    let width: Double
    let height: Double
}

enum MapArtworkFormat: Sendable {
    case svg
    case rasterImage
    case pdf(pageIndex: Int)
}

struct FestivalMapArtwork: Sendable {
    let localFileURL: URL
    let sourceURL: URL?
    let format: MapArtworkFormat
    let logicalSize: MapCanvasSize
    let sha256: String
}

enum FestivalMapContent: Sendable {
    case geographic(
        coordinates: [FestivalPlaceID: FestivalCoordinate]
    )
    case illustrated(
        artwork: FestivalMapArtwork,
        positions: [FestivalPlaceID: NormalizedMapPoint]
    )
}

struct FestivalMap: Identifiable, Sendable {
    typealias ID = String

    let id: ID
    let title: LocalizedText
    let content: FestivalMapContent
}

struct SitePlanDocument: Sendable {
    let title: LocalizedText
    let localFileURL: URL
    let sourceURL: URL?
}

enum FestivalDestination: Hashable, Codable, Sendable {
    case overview
    case artist(Artist.ID, highlightedEventID: Event.ID? = nil)
    case event(Event.ID)
    case place(FestivalPlaceID)
    case information(FestivalInformationPage.ID)
    case news(String)
}

struct FestivalRoute: Hashable, Codable, Sendable {
    let identity: FestivalIdentity
    let destination: FestivalDestination
}

protocol FestivalPublicLinksProviding: Sendable {
    func url(for destination: FestivalDestination) -> URL?
    func destination(for url: URL) -> FestivalDestination?
}

struct FestivalServices: Sendable {
    let news: NewsService?
    let publicLinks: FeatureAvailability<any FestivalPublicLinksProviding>

    init(
        news: NewsService? = nil,
        publicLinks: FeatureAvailability<any FestivalPublicLinksProviding> = .unsupported
    ) {
        self.news = news
        self.publicLinks = publicLinks
    }
}

enum FestivalCatalogError: Error { case invalidRegistration }

typealias FestivalContent = ProgramContent
typealias FestivalEditorialContent = ProgramEditorialContent
typealias ArtistDetails = ProgramArtistDetails
typealias ArtistSummary = ProgramSummary
typealias ArtistGrouping = ProgramGrouping
typealias FestivalAdmissionCategory = ProgramCategory
typealias MapCategory = ProgramCategory

extension ProgramContent: @unchecked @retroactive Sendable {
    var displayText: String {
        let value = texts.resolved()
        return html ? formatString(value) : value
    }
}
extension ProgramEditorialContent: @unchecked @retroactive Sendable {
    var articleText: String {
        article?.displayText.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var nativeLinks: [FestivalLink] { links.compactMap(\.native) }
}
extension ProgramInformationField: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { fieldID }
    var title: LocalizedText { titles }
    var value: LocalizedText { values }
}
extension ProgramArtistDetails: @unchecked @retroactive Sendable {
    convenience init(
        descriptions: FestivalContent, thumbnailURL: URL?, imageURL: URL?, countryCodes: [String],
        links: [FestivalLink], countryDescription: LocalizedText? = nil,
        keywords: [String: [String]] = [:], previewKind: MusicPreviewKind = .automatic,
        previewURL: String? = nil
    ) {
        self.init(
            descriptions: descriptions, thumbnail: thumbnailURL?.absoluteString,
            image: imageURL?.absoluteString,
            countryCodes: countryCodes, links: links.map(\.core),
            countryDescription: countryDescription,
            keywords: keywords,
            previewKind: previewKind, previewURL: previewURL)
    }
}
extension ProgramSummary: @unchecked @retroactive Sendable {}
extension ProgramGroup: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { groupID }
    var title: LocalizedText { titles }
}
extension ProgramGrouping: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { groupingID }
    var title: LocalizedText { titles }
}
extension ProgramCategory: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { categoryID }
    var title: LocalizedText { titles }
    convenience init(
        id: String, title: LocalizedText, systemImageName: String, tintHex: String?,
        darkTintHex: String? = nil
    ) {
        self.init(
            categoryID: id, titles: title, descriptionTexts: nil,
            systemImageName: systemImageName,
            tintHex: tintHex, darkTintHex: darkTintHex)
    }
}

typealias FestivalEditionKind = EditionKind
typealias FestivalUserDataAccess = UserDataAccess
typealias FestivalUserDataPolicy = UserDataPolicy
typealias FestivalNotice = ProgramNotice
typealias FestivalPresentation = ProgramPresentation
typealias FestivalMetadata = ProgramMetadata

extension UserDataPolicy: @unchecked @retroactive Sendable {}
extension ProgramPresentation: @unchecked @retroactive Sendable {}
extension ProgramNotice: @retroactive Identifiable, @unchecked @retroactive Sendable {
    public var id: String { noticeID }
    var title: LocalizedText { titles }
    var message: LocalizedText? { messages }
}
extension ProgramMetadata: @unchecked @retroactive Sendable {
    var identity: FestivalIdentity {
        FestivalIdentity(festivalID: festival.festivalID, editionID: festival.editionID)
    }
    var name: LocalizedText { names }
    var editionLabel: LocalizedText { editionTitles }
    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .gmt }
    var officialLinks: [FestivalLink] { links.compactMap(\.native) }
    var dateRange: DateInterval? {
        guard let start = rangeStart, let end = rangeEnd else { return nil }
        return DateInterval(start: start.date, end: end.date)
    }
    convenience init(
        identity: FestivalIdentity, name: LocalizedText, editionLabel: LocalizedText,
        editionKind: FestivalEditionKind,
        dateRange: DateInterval?, timeZone: TimeZone, defaultLanguage: String,
        officialLinks: [FestivalLink],
        presentation: FestivalPresentation, notices: [FestivalNotice],
        userDataPolicy: FestivalUserDataPolicy
    ) {
        self.init(
            festival: identity.core, names: name, editionTitles: editionLabel,
            editionKind: editionKind,
            rangeStart: dateRange.map { KotlinDouble(value: $0.start.timeIntervalSince1970) },
            rangeEnd: dateRange.map { KotlinDouble(value: $0.end.timeIntervalSince1970) },
            timeZoneID: timeZone.identifier, defaultLanguage: defaultLanguage,
            links: officialLinks.map(\.core),
            presentation: presentation, notices: notices, userDataPolicy: userDataPolicy)
    }
}

extension EventDetailsFeature: @unchecked @retroactive Sendable {}
extension EventDetailContent: @unchecked @retroactive Sendable {}
