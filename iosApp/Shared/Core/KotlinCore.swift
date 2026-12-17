import Combine
import Foundation
import RudolstadtCore

enum KotlinCore {
    static let bridge = CoreBridge()
    static func foldProgramText(_ value: String) -> String {
        normalize(string: value, locale: Locale(identifier: "en_US_POSIX"))
    }
    static let unicodeCollation: any TextCollation = CoreTextCollation(localized: false)
    static let localizedCollation: any TextCollation = CoreTextCollation(localized: true)
    static func ids<S: Sequence>(_ values: S) -> [KotlinLong] where S.Element == Int {
        values.map { KotlinLong(value: Int64($0)) }
    }
}

extension FestivalPlaceID {
    var coreID: String {
        switch self {
        case .numeric(let value): return "n:\(value)"
        case .text(let value): return "t:\(value)"
        }
    }
}

extension FestivalLink {
    var core: ProgramLink {
        ProgramLink(
            linkID: id, titles: title, destination: destination.absoluteString,
            inAppBrowser: openingMode == .inAppBrowser)
    }
}
extension ProgramLink {
    var native: FestivalLink? {
        guard let url = URL(string: destination), url.scheme != nil else { return nil }
        return FestivalLink(
            id: linkID, title: titles, destination: url,
            openingMode: inAppBrowser ? .inAppBrowser : .externalBrowser)
    }
}
extension FestivalProgram {
    func sourceInput(festivalID: String = "rudolstadt", curated: Bool = true, cachedAt: Date? = nil) throws
        -> FestivalProgramInput
    {
        if let sitePlan {
            guard URL(string: sitePlan.sourceURL) != nil,
                sitePlan.locations.allSatisfy({ FestivalPlanCategory(rawValue: $0.category) != nil })
            else { throw FestivalLoadingError.invalidSnapshot }
        }
        return FestivalProgramInput(
            program: FestivalProgram(
                artists: artists, areas: areas, places: places.sorted(by: Stage.precedes),
                events: events.sorted(by: Event.precedes), omittedRecordCount: omittedRecordCount, year: year,
                sitePlan: sitePlan, eventDetails: eventDetails), artistSimilarities: curated ? .bundled : nil,
            walkingDistanceMatrix: curated ? StageWalkingDistanceProvider.bundled : .empty,
            identity: FestivalIdentity(festivalID: festivalID, editionID: String(year)),
            eventDetails: eventDetails.map { .available($0) } ?? .unsupported, cachedAt: cachedAt)
    }
}

private final class CoreTextCollation: NSObject, TextCollation {
    let localized: Bool
    init(localized: Bool) { self.localized = localized }
    func compare(a: String, b: String) -> Int32 {
        if localized { return Int32(a.localizedCaseInsensitiveCompare(b).rawValue) }
        return a == b ? 0 : a < b ? -1 : 1
    }
}

extension FestivalArtistPreference {
    var core: ArtistPreference {
        ArtistPreference(artistID: Int64(artistID), rating: Int32(rating), iconName: iconName)
    }
}
extension FestivalArtistNote {
    var core: ArtistNote { ArtistNote(artistID: Int64(artistID), noteText: noteText) }
}

extension FestivalPlaceID {
    init(coreID: String) {
        if coreID.hasPrefix("n:"), let value = Int(coreID.dropFirst(2)) {
            self = .numeric(value)
        } else {
            self = .text(String(coreID.dropFirst(2)))
        }
    }
}

extension RudolstadtPayload: @unchecked @retroactive Sendable {}
extension RudolstadtRecords: @unchecked @retroactive Sendable {}

extension ArtistPreference {
    var native: FestivalArtistPreference {
        FestivalArtistPreference(artistID: Int(artistID), rating: Int(rating), iconName: iconName)
    }
}

extension FestivalIdentity {
    var core: RudolstadtCore.FestivalIdentity {
        RudolstadtCore.FestivalIdentity(festivalID: festivalID, editionID: editionID)
    }
}

@MainActor class KotlinStateStore<State: AnyObject>: ObservableObject {
    nonisolated let objectWillChange = ObservableObjectPublisher()
    private let source: StateCell<State>
    private var observations: [StateSubscription] = []
    var state: State { source.current }

    init(_ source: StateCell<State>) {
        self.source = source
        forwardChanges(from: source)
    }

    func forwardChanges<Value: AnyObject>(from cell: StateCell<Value>) {
        observe(cell) { [weak self] _ in self?.objectWillChange.send() }
    }

    func observe<Value: AnyObject>(_ cell: StateCell<Value>, change: @escaping (Value) -> Void) {
        observations.append(cell.observe(observer: change))
    }

    deinit { observations.forEach { $0.cancel() } }
}

extension KotlinDouble { var date: Date { Date(timeIntervalSince1970: doubleValue) } }
