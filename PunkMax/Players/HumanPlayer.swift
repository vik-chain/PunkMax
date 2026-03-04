import UIKit

final class HumanPlayer: PlayerProtocol {
    let id: PlayerID
    var state: PlayerState
    let inputSource: InputProtocol
    let color: UIColor
    let isHuman: Bool = true

    let touchHandler: TouchInputHandler

    init(id: PlayerID = UUID(), spawnPoint: SIMD3<Float>, spawnHeading: Float, color: UIColor) {
        self.id = id
        self.state = PlayerState(position: spawnPoint, heading: spawnHeading)
        self.color = color
        let handler = TouchInputHandler()
        self.touchHandler = handler
        self.inputSource = handler
    }
}
