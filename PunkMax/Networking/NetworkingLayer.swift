import Foundation

/// Placeholder protocol — implement for real multiplayer in Phase 10+.
protocol NetworkingLayer: AnyObject {
    func sendInputSnapshot(_ snapshot: InputSnapshot)
    func receiveSnapshots() -> [InputSnapshot]
    func connect(roomID: String) async throws
    func disconnect()
}
