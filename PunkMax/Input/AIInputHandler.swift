import Foundation

final class AIInputHandler: InputProtocol {
    private(set) var turnIntent: TurnIntent = .none

    func set(_ intent: TurnIntent) {
        turnIntent = intent
    }

    func reset() {
        turnIntent = .none
    }
}
