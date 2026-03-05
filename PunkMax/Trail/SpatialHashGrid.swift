import Foundation
import simd

struct HashKey: Hashable {
    let x: Int
    let z: Int
}

final class SpatialHashGrid {
    private(set) var grid: [HashKey: PlayerID] = [:]
    private let cellSize: Float

    init(cellSize: Float = Constants.cellSize) {
        self.cellSize = cellSize
        grid.reserveCapacity(50_000)
    }

    func insert(_ point: SIMD3<Float>, playerID: PlayerID) {
        let key = hashKey(for: point)
        // Note: same-cell trail points overwrite; in practice radius:2 queries in CollisionSystem compensate for this
        grid[key] = playerID
    }

    func query(_ point: SIMD3<Float>) -> PlayerID? {
        grid[hashKey(for: point)]
    }

    /// Returns ALL distinct playerIDs found in the (2*radius+1)² cell neighborhood.
    /// Checking all hits prevents a self-trail hit from hiding a nearby enemy trail.
    func queryNeighborhood(_ point: SIMD3<Float>, radius: Int = 1) -> Set<PlayerID> {
        var found = Set<PlayerID>()
        let cx = Int(floor(point.x / cellSize))
        let cz = Int(floor(point.z / cellSize))
        for dx in -radius...radius {
            for dz in -radius...radius {
                if let id = grid[HashKey(x: cx + dx, z: cz + dz)] {
                    found.insert(id)
                }
            }
        }
        return found
    }

    func clear() {
        grid.removeAll(keepingCapacity: true)
    }

    private func hashKey(for point: SIMD3<Float>) -> HashKey {
        HashKey(x: Int(floor(point.x / cellSize)),
                z: Int(floor(point.z / cellSize)))
    }
}
