import Foundation

protocol NetworkingLayer: AnyObject {
    /// True if this device is the match host (determines player slot and config authority).
    var isHost: Bool { get }
    func sendInputSnapshot(_ snapshot: InputSnapshot)
    func receiveSnapshots() -> [InputSnapshot]
    func connect(roomID: String) async throws
    func disconnect()
}
