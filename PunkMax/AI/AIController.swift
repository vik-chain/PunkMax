import Foundation
import simd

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
    ) -> TurnIntent {
        frameCounter += 1

        // Compute new decision when delay expires
        if frameCounter >= difficulty.reactionDelay {
            frameCounter = 0
            pendingIntent = AIBehavior.decide(
                position: state.position,
                heading: state.heading,
                grid: grid,
                map: map,
                difficulty: difficulty
            )
        }

        return pendingIntent
    }

    func reset() {
        frameCounter = 0
        pendingIntent = .none
    }
}
