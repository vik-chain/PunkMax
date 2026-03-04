import UIKit

final class TouchInputHandler: InputProtocol {
    private(set) var turnIntent: TurnIntent = .none
    private(set) var jumpIntent: Bool = false
    private(set) var boostIntent: Bool = false

    func handleTouchBegan(_ touch: UITouch, in view: UIView) {
        updateIntent(from: touch, in: view)
    }

    func handleTouchMoved(_ touch: UITouch, in view: UIView) {
        updateIntent(from: touch, in: view)
    }

    func handleTouchEnded(_ touch: UITouch, in view: UIView) {
        turnIntent = .none
        jumpIntent = false
        boostIntent = false
    }

    func handleTouchCancelled(_ touch: UITouch, in view: UIView) {
        turnIntent = .none
        jumpIntent = false
        boostIntent = false
    }

    private func updateIntent(from touch: UITouch, in view: UIView) {
        let location = touch.location(in: view)
        let width  = view.bounds.width
        let height = view.bounds.height

        // Boost zone: bottom-left corner (x: 10–40%, y: bottom 45%)
        let isBoostZoneX = location.x > width * 0.10 && location.x < width * 0.40
        let isBoostZoneY = location.y > height * 0.55
        if isBoostZoneX && isBoostZoneY {
            boostIntent = true
            jumpIntent = false
            turnIntent = .none
            return
        }

        // Jump zone: middle of bottom-right (x: 60–88%, y: bottom 45%)
        let isJumpZoneX = location.x > width * 0.60 && location.x < width * 0.88
        let isJumpZoneY = location.y > height * 0.55
        if isJumpZoneX && isJumpZoneY {
            jumpIntent = true
            boostIntent = false
            turnIntent = .none
            return
        }

        // Turn zone: left half → right turn, right half → left turn
        // (screen-space mapping: camera looks along player heading, so world-left = screen-right)
        boostIntent = false
        jumpIntent = false
        turnIntent = location.x < width / 2 ? .right : .left
    }

    func reset() {
        turnIntent = .none
        jumpIntent = false
        boostIntent = false
    }
}
