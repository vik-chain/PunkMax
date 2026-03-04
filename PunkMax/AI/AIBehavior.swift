import Foundation
import simd

struct AIBehavior {
    static func countClearCells(
        from position: SIMD3<Float>,
        heading: Float,
        cells: Int,
        grid: SpatialHashGrid,
        map: any MapProtocol
    ) -> Int {
        var count = 0
        let forward = SIMD3<Float>(sin(heading), 0, cos(heading))
        let step = Constants.cellSize * 1.5

        for i in 1...cells {
            let testPos = position + forward * (step * Float(i))
            if !map.isInBounds(testPos) { break }
            if grid.queryNeighborhood(testPos, radius: 0) != nil { break }
            count += 1
        }
        return count
    }

    static func decide(
        position: SIMD3<Float>,
        heading: Float,
        grid: SpatialHashGrid,
        map: any MapProtocol,
        difficulty: AIDifficulty
    ) -> TurnIntent {
        let forwardClear = countClearCells(from: position, heading: heading, cells: difficulty.lookaheadCells, grid: grid, map: map)
        let leftHeading  = heading - .pi / 2.0
        let rightHeading = heading + .pi / 2.0
        let leftClear    = countClearCells(from: position, heading: leftHeading,  cells: difficulty.lookaheadCells, grid: grid, map: map)
        let rightClear   = countClearCells(from: position, heading: rightHeading, cells: difficulty.lookaheadCells, grid: grid, map: map)

        // Random chance to make a non-optimal decision (difficulty-scaled)
        if difficulty.randomTurnChance > 0, Double.random(in: 0...1) < difficulty.randomTurnChance {
            return [TurnIntent.none, .left, .right].randomElement()!
        }

        // All paths blocked — try turning anyway
        if forwardClear == 0 && leftClear == 0 && rightClear == 0 {
            return Bool.random() ? .left : .right
        }

        // Forward is good, forward-bias
        if forwardClear >= leftClear && forwardClear >= rightClear {
            return .none
        }

        // Pick best turn
        if leftClear > rightClear {
            return .left
        } else if rightClear > leftClear {
            return .right
        } else {
            return .none  // tie: go straight (forward bias)
        }
    }
}
