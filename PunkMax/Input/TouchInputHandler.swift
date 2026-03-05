import UIKit

final class TouchInputHandler: InputProtocol {

    // Per-UITouch zone tracking — each finger is classified once and locked (for action zones)
    private var touchZones: [ObjectIdentifier: TouchZone] = [:]

    private enum TouchZone {
        case turn(TurnIntent), jump, boost
    }

    // Composite intent derived from all active touches after every event
    private(set) var turnIntent: TurnIntent = .none
    private(set) var jumpIntent: Bool = false
    private(set) var boostIntent: Bool = false

    func handleTouchBegan(_ touch: UITouch, in view: UIView) {
        touchZones[ObjectIdentifier(touch)] = zone(for: touch, in: view)
        recompute()
    }

    func handleTouchMoved(_ touch: UITouch, in view: UIView) {
        // Action-zone touches (jump/boost) stay locked — only update turn touches
        let id = ObjectIdentifier(touch)
        if case .turn = touchZones[id] {
            touchZones[id] = zone(for: touch, in: view)
            recompute()
        }
    }

    func handleTouchEnded(_ touch: UITouch, in view: UIView) {
        touchZones.removeValue(forKey: ObjectIdentifier(touch))
        recompute()
    }

    func handleTouchCancelled(_ touch: UITouch, in view: UIView) {
        touchZones.removeValue(forKey: ObjectIdentifier(touch))
        recompute()
    }

    private func zone(for touch: UITouch, in view: UIView) -> TouchZone {
        let loc = touch.location(in: view)
        let w = view.bounds.width
        let h = view.bounds.height

        // Boost: bottom-left (4–36% x, bottom 40% y)
        if loc.x > w * 0.04 && loc.x < w * 0.36 && loc.y > h * 0.60 {
            return .boost
        }

        // Jump: bottom-right (60%–100% x, bottom 40% y) — extends to right edge so visual indicator is always inside
        if loc.x > w * 0.60 && loc.y > h * 0.60 {
            return .jump
        }

        // Turn zone: left half → right turn, right half → left turn
        // (screen-space: camera looks along player heading, world-left = screen-right)
        return .turn(loc.x < w / 2 ? .right : .left)
    }

    private func recompute() {
        var turn: TurnIntent = .none
        var jump = false
        var boost = false
        // Collect all zone states — order-independent pass
        for z in touchZones.values {
            switch z {
            case .jump:        jump = true
            case .boost:       boost = true
            case .turn(let t): turn = t
            }
        }
        // Action zones always suppress turn, regardless of dictionary iteration order
        if jump || boost { turn = .none }
        turnIntent = turn
        jumpIntent = jump
        boostIntent = boost
    }

    func reset() {
        touchZones.removeAll()
        turnIntent = .none
        jumpIntent = false
        boostIntent = false
    }
}
