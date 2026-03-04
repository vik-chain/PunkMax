import Foundation

final class AIInputHandler: InputProtocol {
    private(set) var turnIntent: TurnIntent = .none
    private(set) var jumpIntent: Bool = false
    private(set) var boostIntent: Bool = false

    func set(_ intent: TurnIntent) {
        turnIntent = intent
    }

    func apply(_ decision: AIDecision) {
        turnIntent  = decision.turnIntent
        jumpIntent  = decision.jumpIntent
        boostIntent = decision.boostIntent
    }

    func reset() {
        turnIntent  = .none
        jumpIntent  = false
        boostIntent = false
    }
}
