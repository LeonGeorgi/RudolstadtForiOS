import Foundation
import RudolstadtCore

typealias StageWalkingDistanceMatrix = WalkingDistanceMatrix
extension WalkingDistanceMatrix: @unchecked @retroactive Sendable {
    static let empty = WalkingDistanceMatrix(distances: [:])
}

extension TransferEstimator {
    convenience init(stages: [Stage], matrix: StageWalkingDistanceMatrix) {
        self.init(locations: stages, matrix: matrix, policy: .companion.standard)
    }
}
