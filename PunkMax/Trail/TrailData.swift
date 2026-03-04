import Foundation
import simd

final class TrailData {
    let playerID: PlayerID
    private(set) var points: [SIMD3<Float>]
    private var lastInsertedPoint: SIMD3<Float>?

    init(playerID: PlayerID) {
        self.playerID = playerID
        self.points = []
        self.points.reserveCapacity(Constants.maxTrailPoints)
    }

    var count: Int { points.count }

    var approximateLength: Float {
        Float(points.count) * Constants.minSegmentLength
    }

    func tryAppend(_ position: SIMD3<Float>) -> Bool {
        guard let last = lastInsertedPoint else {
            points.append(position)
            lastInsertedPoint = position
            return true
        }
        let dx = position.x - last.x
        let dz = position.z - last.z
        let dist = sqrt(dx * dx + dz * dz)
        if dist >= Constants.minSegmentLength {
            points.append(position)
            lastInsertedPoint = position
            return true
        }
        return false
    }

    func reset() {
        points.removeAll(keepingCapacity: true)
        lastInsertedPoint = nil
    }
}
