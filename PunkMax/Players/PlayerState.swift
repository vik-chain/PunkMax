import Foundation
import simd

struct PlayerState: Codable, Equatable {
    var position: SIMD3<Float>
    var heading: Float      // radians, measured from +Z axis, clockwise
    var speed: Float
    var isAlive: Bool
    var trailLength: Float
    var survivalTime: TimeInterval
    var isJumping: Bool      = false
    var jumpTimer: Float     = 0      // 0...jumpDuration
    var jumpCharge: Float    = 1.0    // 0...1.0 (1 = ready)
    var isBoostActive: Bool  = false
    var boostTimer: Float    = 0      // 0...boostDuration
    var boostCharge: Float   = 1.0    // 0...1.0 (1 = ready)

    init(position: SIMD3<Float>, heading: Float) {
        self.position = position
        self.heading = heading
        self.speed = Constants.playerSpeed
        self.isAlive = true
        self.trailLength = 0
        self.survivalTime = 0
    }

    var forwardVector: SIMD3<Float> {
        SIMD3<Float>(sin(heading), 0, cos(heading))
    }

    var leftVector: SIMD3<Float> {
        SIMD3<Float>(-cos(heading), 0, sin(heading))
    }
}
