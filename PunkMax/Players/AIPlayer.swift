import UIKit

final class AIPlayer: PlayerProtocol {
    let id: PlayerID
    var state: PlayerState
    let inputSource: InputProtocol
    let color: UIColor
    let isHuman: Bool = false

    let aiHandler: AIInputHandler
    let controller: AIController

    init(id: PlayerID = UUID(), spawnPoint: SIMD3<Float>, spawnHeading: Float, color: UIColor, difficulty: AIDifficulty) {
        self.id = id
        self.state = PlayerState(position: spawnPoint, heading: spawnHeading)
        self.color = color
        let handler = AIInputHandler()
        self.aiHandler = handler
        self.inputSource = handler
        self.controller = AIController(difficulty: difficulty)
    }
}
