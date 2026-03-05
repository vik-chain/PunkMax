import UIKit
import simd

enum Constants {
    // Arena — large enough that players have time to react
    static let arenaSize: Float = 200.0
    static let arenaHalf: Float = arenaSize / 2.0
    static let wallHeight: Float = 5.0
    static let wallThickness: Float = 1.0

    // Player
    static let playerRadius: Float = 1.0
    static let playerSpeed: Float = 22.0
    static let maxPlayerSpeed: Float = 22.0   // constant speed, no accel
    static let speedAcceleration: Float = 0.0
    static let snapTurnAngle: Float = .pi / 2  // 90° instant turn

    // Trail
    static let trailWidth: Float = 0.4
    static let trailHeight: Float = 2.0
    static let minSegmentLength: Float = 0.15
    static let maxTrailPoints: Int = 10_000
    static let gracePeriodSelf: TimeInterval = 0.0   // unused: safeTrailHeadCount queue handles self-collision instead
    static let gracePeriodOther: TimeInterval = 0.5  // 0.5s = ~11 units at speed 22; was 2.0
    static let safeTrailHeadCount: Int = 8           // ~3 units excluded — enough to avoid false self-collision after turns

    // Jump
    static let jumpHeight: Float        = 8.0   // peak Y above surface
    static let jumpDuration: Float      = 0.9   // total arc time (seconds)
    static let jumpRechargeTime: Float  = 15.0  // seconds to fully recharge

    // Boost
    static let boostDuration: Float        = 3.0    // seconds of boosted speed
    static let boostRechargeTime: Float    = 15.0   // seconds to fully recharge
    static let boostSpeedMultiplier: Float = 2.0    // 2× speed while active

    // Spatial hash
    static let cellSize: Float = trailWidth

    // Match
    static let roundDuration: TimeInterval = 120.0
    static let winsToWin: Int = 3
    static let betweenRoundDelay: TimeInterval = 3.0
    static let mapPreviewDuration: TimeInterval = 2.0

    // Camera — overhead follow cam (~42° down angle)
    static let cameraHeight: Float      = 20.0  // world Y above player ground pos
    static let cameraBehind: Float      = 12.0  // units behind player
    static let cameraLookAhead: Float   = 10.0  // target point ahead
    static let cameraLerpXZ: Float      = 0.12  // per-frame position lerp factor (× 60 × dt)
    static let cameraHeadingLerp: Float = 0.12  // per-frame heading lerp (smooth after snap turns)

    // Lighting
    static let directionalLightIntensity: CGFloat = 1000
    static let ambientLightIntensity: CGFloat = 200
    static let trailEmissionIntensity: CGFloat = 2.0
    static let playerEmissionIntensity: CGFloat = 1.5

    // Colors
    static let playerColors: [UIColor] = [
        UIColor(red: 0.0, green: 0.9, blue: 1.0, alpha: 1.0),   // cyan  (human)
        UIColor(red: 1.0, green: 0.2, blue: 0.4, alpha: 1.0),   // pink
        UIColor(red: 0.4, green: 1.0, blue: 0.2, alpha: 1.0),   // lime
        UIColor(red: 1.0, green: 0.6, blue: 0.0, alpha: 1.0),   // orange
    ]

    // Spawn at 50 units from center, all facing inward — 50 units from wall
    static let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(-50, 0, -50),
        SIMD3<Float>( 50, 0, -50),
        SIMD3<Float>( 50, 0,  50),
        SIMD3<Float>(-50, 0,  50),
    ]
    static let spawnHeadings: [Float] = [
        Float.pi / 2,    // Player 0 (-50,0,-50): moves +X (rightward along top edge)
        0,               // Player 1 (50,0,-50):  moves +Z (downward along right edge)
        -Float.pi / 2,   // Player 2 (50,0,50):   moves -X (leftward along bottom edge)
        Float.pi,        // Player 3 (-50,0,50):  moves -Z (upward along left edge)
    ]
}
