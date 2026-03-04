import Foundation
import simd

struct AIDecision {
    var turnIntent: TurnIntent = .none
    var jumpIntent: Bool = false
    var boostIntent: Bool = false
}

final class AIController {
    let difficulty: AIDifficulty
    private var frameCounter: Int = 0
    private var pendingIntent: TurnIntent = .none

    init(difficulty: AIDifficulty) {
        self.difficulty = difficulty
    }

    func decide(
        state: PlayerState,
        grid: SpatialHashGrid,
        map: any MapProtocol
    ) -> AIDecision {
        var decision = AIDecision()

        // Turn: re-evaluated at reactionDelay intervals
        frameCounter += 1
        if frameCounter >= difficulty.reactionDelay {
            frameCounter = 0
            pendingIntent = AIBehavior.decideTurn(
                position: state.position,
                heading: state.heading,
                grid: grid,
                map: map,
                difficulty: difficulty
            )
        }
        decision.turnIntent = pendingIntent

        // Jump and boost: evaluated every frame (time-critical actions)
        decision.jumpIntent  = AIBehavior.shouldJump(state: state, grid: grid, map: map, difficulty: difficulty)
        decision.boostIntent = AIBehavior.shouldBoost(state: state, grid: grid, map: map, difficulty: difficulty)

        return decision
    }

    func reset() {
        frameCounter = 0
        pendingIntent = .none
    }
}
