import Foundation

/// Serializable per-frame input state — ready for multiplayer networking.
struct InputSnapshot: Codable {
    let playerID: PlayerID
    let turnIntent: TurnIntent
    let jumpIntent: Bool
    let boostIntent: Bool
    let frameTimestamp: TimeInterval
}
