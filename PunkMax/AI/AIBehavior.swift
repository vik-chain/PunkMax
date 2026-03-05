import Foundation
import simd

struct AIBehavior {

    // MARK: - Line-of-sight clearance

    /// Returns units of clear space ahead along a heading (up to maxUnits).
    static func lineClear(
        from position: SIMD3<Float>,
        heading: Float,
        maxUnits: Float,
        grid: SpatialHashGrid,
        map: any MapProtocol
    ) -> Float {
        let step: Float = Constants.cellSize * 2   // 0.8 unit checks
        let fwd = SIMD3<Float>(sin(heading), 0, cos(heading))
        let numSteps = max(1, Int(maxUnits / step))
        for i in 1...numSteps {
            let testPos = position + fwd * (step * Float(i))
            if !map.isInBounds(testPos) || !grid.queryNeighborhood(testPos, radius: 1).isEmpty {
                return step * Float(i - 1)
            }
        }
        return maxUnits
    }

    /// Returns true if the first obstacle within maxDist is a trail (not a boundary wall).
    /// Used to decide whether jumping over the obstacle makes sense.
    static func trailAhead(
        from position: SIMD3<Float>,
        heading: Float,
        within maxDist: Float,
        grid: SpatialHashGrid,
        map: any MapProtocol
    ) -> Bool {
        let step: Float = Constants.cellSize * 2
        let fwd = SIMD3<Float>(sin(heading), 0, cos(heading))
        let numSteps = max(1, Int(maxDist / step))
        for i in 1...numSteps {
            let testPos = position + fwd * (step * Float(i))
            if !map.isInBounds(testPos) { return false }   // boundary — jumping won't help
            if !grid.queryNeighborhood(testPos, radius: 1).isEmpty { return true }
        }
        return false
    }

    // MARK: - Flood-fill open-space score (BFS, index-based for O(n) performance)

    static func floodCount(
        from start: SIMD3<Float>,
        budget: Int,
        grid: SpatialHashGrid,
        map: any MapProtocol
    ) -> Int {
        let cs = Constants.cellSize * 4  // 1.6 unit BFS step
        var visited = Set<Int>(minimumCapacity: min(budget, 2048))
        var queue = ContiguousArray<SIMD3<Float>>()
        queue.reserveCapacity(min(budget * 2, 4096))
        queue.append(start)
        var head = 0
        var count = 0
        let dirs: [SIMD3<Float>] = [
            SIMD3<Float>(cs, 0, 0), SIMD3<Float>(-cs, 0, 0),
            SIMD3<Float>(0, 0, cs), SIMD3<Float>(0, 0, -cs)
        ]
        while head < queue.count && count < budget {
            let pos = queue[head]; head += 1
            let ix = Int(pos.x / cs)
            let iz = Int(pos.z / cs)
            let key = ix &* 73856093 ^ iz
            guard visited.insert(key).inserted else { continue }
            guard map.isInBounds(pos),
                  grid.queryNeighborhood(pos, radius: 2).isEmpty else { continue }
            count += 1
            for d in dirs { queue.append(pos + d) }
        }
        return count
    }

    // MARK: - Turn decision

    static func decideTurn(
        position: SIMD3<Float>,
        heading: Float,
        grid: SpatialHashGrid,
        map: any MapProtocol,
        difficulty: AIDifficulty
    ) -> TurnIntent {
        let leftH  = heading - .pi / 2
        let rightH = heading + .pi / 2

        let fwdClear   = lineClear(from: position, heading: heading, maxUnits: 80, grid: grid, map: map)
        let leftClear  = lineClear(from: position, heading: leftH,   maxUnits: 80, grid: grid, map: map)
        let rightClear = lineClear(from: position, heading: rightH,  maxUnits: 80, grid: grid, map: map)

        // Small random error for Easy — very rare, not suicidal
        if difficulty.randomTurnChance > 0, Double.random(in: 0...1) < difficulty.randomTurnChance {
            return [TurnIntent.none, .left, .right].randomElement()!
        }

        let minSafe = difficulty.minSafeUnits
        let budget  = difficulty.floodBudget
        let bfsStep = Constants.cellSize * 4

        // Score only directions that clear the minimum safety distance
        var safeScores: [(TurnIntent, Int)] = []
        if fwdClear >= minSafe {
            let probe = position + SIMD3<Float>(sin(heading), 0, cos(heading)) * bfsStep
            safeScores.append((.none, floodCount(from: probe, budget: budget, grid: grid, map: map)))
        }
        if leftClear >= minSafe {
            let probe = position + SIMD3<Float>(sin(leftH), 0, cos(leftH)) * bfsStep
            safeScores.append((.left, floodCount(from: probe, budget: budget, grid: grid, map: map)))
        }
        if rightClear >= minSafe {
            let probe = position + SIMD3<Float>(sin(rightH), 0, cos(rightH)) * bfsStep
            safeScores.append((.right, floodCount(from: probe, budget: budget, grid: grid, map: map)))
        }

        if let best = safeScores.max(by: { $0.1 < $1.1 }) {
            return best.0
        }

        // All directions under safety threshold — pick whichever has the most raw clearance
        if fwdClear >= leftClear && fwdClear >= rightClear { return .none }
        return leftClear > rightClear ? .left : .right
    }

    // MARK: - Jump decision

    static func shouldJump(
        state: PlayerState,
        grid: SpatialHashGrid,
        map: any MapProtocol,
        difficulty: AIDifficulty
    ) -> Bool {
        guard !state.isJumping,
              state.jumpCharge >= 1.0,
              let triggerDist = difficulty.jumpTriggerUnits else { return false }

        // Only jump over trails, not walls (jumping into a void doesn't help)
        guard trailAhead(from: state.position, heading: state.heading,
                         within: triggerDist, grid: grid, map: map) else { return false }

        // Landing spot (after full jump arc) must be in bounds and clear
        let fwd = SIMD3<Float>(sin(state.heading), 0, cos(state.heading))
        let jumpTravelDist = Constants.playerSpeed * Constants.jumpDuration
        let landingPos = state.position + fwd * jumpTravelDist
        guard map.isInBounds(landingPos) else { return false }

        // There should be meaningful space beyond where we're jumping to
        let clearAfterJump = lineClear(from: landingPos, heading: state.heading,
                                       maxUnits: 20, grid: grid, map: map)
        return clearAfterJump > 8
    }

    // MARK: - Boost decision

    static func shouldBoost(
        state: PlayerState,
        grid: SpatialHashGrid,
        map: any MapProtocol,
        difficulty: AIDifficulty
    ) -> Bool {
        guard !state.isBoostActive,
              state.boostCharge >= 1.0,
              let minClear = difficulty.minClearUnitsForBoost else { return false }

        // Only boost when a long clear run is ahead (otherwise 2× speed → faster crash)
        let ahead = lineClear(from: state.position, heading: state.heading,
                              maxUnits: minClear + 1, grid: grid, map: map)
        return ahead >= minClear
    }
}
