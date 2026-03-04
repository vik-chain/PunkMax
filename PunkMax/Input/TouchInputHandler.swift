import UIKit

final class TouchInputHandler: InputProtocol {
    private(set) var turnIntent: TurnIntent = .none

    private var screenWidth: CGFloat = UIScreen.main.bounds.width

    func handleTouchBegan(_ touch: UITouch, in view: UIView) {
        updateIntent(from: touch, in: view)
    }

    func handleTouchMoved(_ touch: UITouch, in view: UIView) {
        updateIntent(from: touch, in: view)
    }

    func handleTouchEnded(_ touch: UITouch, in view: UIView) {
        turnIntent = .none
    }

    func handleTouchCancelled(_ touch: UITouch, in view: UIView) {
        turnIntent = .none
    }

    private func updateIntent(from touch: UITouch, in view: UIView) {
        let location = touch.location(in: view)
        let midX = view.bounds.width / 2
        turnIntent = location.x < midX ? .left : .right
    }

    func reset() {
        turnIntent = .none
    }
}
