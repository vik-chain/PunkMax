import UIKit

/// Placeholder remote player — driven by network input snapshots.
/// Conforms to PlayerProtocol so GameEngine treats it identically to HumanPlayer/AIPlayer.
final class RemotePlayer: PlayerProtocol {
    let id: PlayerID
    var state: PlayerState
    let inputSource: InputProtocol
    let color: UIColor
    let isHuman: Bool = false

    private let remoteInput = RemoteInputHandler()

    init(id: PlayerID = UUID(), spawnPoint: SIMD3<Float>, spawnHeading: Float, color: UIColor) {
        self.id = id
        self.state = PlayerState(position: spawnPoint, heading: spawnHeading)
        self.color = color
        self.inputSource = remoteInput
    }

    func applySnapshot(_ snapshot: InputSnapshot) {
        remoteInput.set(turnIntent: snapshot.turnIntent, jumpIntent: snapshot.jumpIntent, boostIntent: snapshot.boostIntent)
    }
}

private final class RemoteInputHandler: InputProtocol {
    private(set) var turnIntent: TurnIntent = .none
    private(set) var jumpIntent: Bool = false
    private(set) var boostIntent: Bool = false
    func set(turnIntent: TurnIntent, jumpIntent: Bool, boostIntent: Bool) {
        self.turnIntent = turnIntent
        self.jumpIntent = jumpIntent
        self.boostIntent = boostIntent
    }
}
