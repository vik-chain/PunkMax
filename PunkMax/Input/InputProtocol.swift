import Foundation

enum TurnIntent: Int, Codable {
    case none  = 0
    case left  = -1
    case right = 1
}

protocol InputProtocol: AnyObject {
    var turnIntent: TurnIntent { get }
    var jumpIntent: Bool { get }
    var boostIntent: Bool { get }
}
