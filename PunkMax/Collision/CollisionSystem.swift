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

            // Skip airborne players — no collision while jumping (required for void maps)
            if player.state.isJumping || pos.y > Constants.trailHeight + 0.5 { continue }

            // Wall/boundary check
            if !map.isInBounds(pos) {
                eliminated.insert(player.id)
                continue
            }

            // Trail collision — check all playerIDs in the neighborhood.
            // Checking all (not just first) prevents a self-trail hit from hiding an enemy trail.
            let hitOwners = grid.queryNeighborhood(pos, radius: 3)
            for hitOwner in hitOwners {
                if hitOwner == player.id {
                    if elapsed > Constants.gracePeriodSelf {
                        eliminated.insert(player.id)
                        break
                    }
                } else {
                    if elapsed > Constants.gracePeriodOther {
                        eliminated.insert(player.id)
                        break
                    }
                }
            }
        }

        return eliminated
    }
}
