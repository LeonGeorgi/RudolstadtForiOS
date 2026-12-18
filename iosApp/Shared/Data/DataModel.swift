import Foundation
import RudolstadtCore

typealias Artist = ProgramArtist
typealias Area = ProgramArea
typealias Stage = ProgramPlace
typealias Event = ProgramOccurrence
typealias Tag = ProgramTag

extension ProgramDetailCatalog: @unchecked @retroactive Sendable {}

extension FestivalProgram: @unchecked @retroactive Sendable {}

struct FestivalData: Sendable {
    let coreProgram: FestivalProgram
    let artists: [Artist]
    let areas: [Area]
    let stages: [Stage]
    let events: [Event]
    let tags: [Tag]
    let artistSimilarities: ArtistSimilarityCatalog?
    let walkingDistanceMatrix: StageWalkingDistanceMatrix
    let festivalYear: Int
    let days: [FestivalDay]
    let identity: FestivalIdentity?
    let features: FestivalFeatures
    let metadata: FestivalMetadata?
    let programDetails: ProgramDetailCatalog
    var provenance: FestivalDataProvenance?

    var omittedRecordCount: Int { Int(coreProgram.omittedRecordCount) }

    init(
        program: FestivalProgram, artistSimilarities: ArtistSimilarityCatalog? = nil,
        walkingDistanceMatrix: StageWalkingDistanceMatrix = .empty, days: [FestivalDay] = [],
        identity: FestivalIdentity? = nil, provenance: FestivalDataProvenance? = nil,
        features: FestivalFeatures = FestivalFeatures(), metadata: FestivalMetadata? = nil
    ) {
        coreProgram = program
        artists = program.artists
        areas = program.areas
        stages = program.places
        events = program.events
        // Discovery on Apple follows the first occurrence in the sorted program.
        var seen = Set<String>()
        tags = events.flatMap(\.tags).filter { seen.insert($0.tagID).inserted }
        self.artistSimilarities = artistSimilarities
        self.walkingDistanceMatrix = walkingDistanceMatrix
        self.days = days
        self.identity = metadata?.identity ?? identity
        self.provenance = provenance
        self.metadata = metadata
        festivalYear = metadata.map { edition in
            days.first.map { Int($0.date.year) } ?? Int(edition.identity.editionID) ?? Int(program.year)
        } ?? Int(program.year)
        self.features = metadata == nil ? features : features.validatingMaps(for: stages)

        let transfer: any TransferSource
        if let catalog = features.prepared?.distances {
            transfer = catalog
        } else if metadata == nil {
            transfer = TransferEstimator(stages: stages, matrix: walkingDistanceMatrix)
        } else {
            transfer = TransferEstimator(stages: [], matrix: .empty)
        }
        programDetails = ProgramDetailCatalog(
            program: program, transfer: transfer,
            similarities: metadata == nil ? artistSimilarities?.matchingYear(festivalYear) : features.prepared?.similarities)
    }

    init(
        artists: [Artist], areas: [Area], stages: [Stage], events: [Event], omittedRecordCount: Int = 0,
        artistSimilarities: ArtistSimilarityCatalog? = nil,
        walkingDistanceMatrix: StageWalkingDistanceMatrix = .empty,
        festivalYear: Int = FestivalConfiguration.year, days: [FestivalDay] = [],
        identity: FestivalIdentity? = nil, features: FestivalFeatures = FestivalFeatures()
    ) {
        self.init(
            program: FestivalProgram(
                artists: artists, areas: areas, places: stages, events: events,
                omittedRecordCount: Int32(omittedRecordCount), year: Int32(festivalYear), sitePlan: nil,
                eventDetails: features.eventDetails.value), artistSimilarities: artistSimilarities,
            walkingDistanceMatrix: walkingDistanceMatrix, days: days, identity: identity, features: features)
    }

    var festivalMonth: Int {
        events.compactMap(\.knownDate).min()
            .map { FestivalDateUtilities.festivalCalendar.component(.month, from: $0) } ?? 7
    }
}
