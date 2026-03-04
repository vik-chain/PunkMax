import Foundation
import simd

struct CollisionResult {
    let eliminated: Set<PlayerID>
}

final class CollisionSystem {
    static func check(
        players: [any PlayerProtocol],
        grid: SpatialHashGrid,
        map: any MapProtocol,
        gracePeriodElapsed: [PlayerID: TimeInterval]
    ) -> Set<PlayerID> {
        var eliminated = Set<PlayerID>()

        for player in players where player.state.isAlive {
            let pos = player.state.position
            let elapsed = gracePeriodElapsed[player.id] ?? 0

            // Wall/boundary check
            if !map.isInBounds(pos) {
                eliminated.insert(player.id)
                continue
            }

            // Skip airborne players — no trail collision while jumping
            if pos.y > Constants.trailHeight + 0.5 { continue }

            // Trail collision (neighborhood query)
            if let hitOwner = grid.queryNeighborhood(pos, radius: 2) {
                // Self-collision only allowed after grace period
                if hitOwner == player.id {
                    if elapsed > Constants.gracePeriodSelf {
                        eliminated.insert(player.id)
                    }
                } else {
                    // Other player's trail — allowed after shorter grace period
                    if elapsed > Constants.gracePeriodOther {
                        eliminated.insert(player.id)
                    }
                }
            }
        }

        return eliminated
    }
}
