import SceneKit
import simd

enum MapType: String, CaseIterable, Codable, Identifiable, Equatable {
    case baseArena     = "Base Arena"
    case circularArena = "Iris"
    case advancedArena = "Advanced Arena"
    case gridLock      = "Grid Lock"
    case bullseye      = "Bullseye"
    case divide        = "Divide"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var description: String {
        switch self {
        case .baseArena:     return "Classic square grid. No obstacles."
        case .circularArena: return "Close quarters. Start together, survive the crossfire."
        case .advancedArena: return "Platforms, ramps, and obstacles."
        case .gridLock:      return "Four chambers. One courtyard. No mercy."
        case .bullseye:      return "Orbit the void or fall into it."
        case .divide:        return "Two sides. One gap. Cross at your own risk."
        }
    }

    var iconName: String {
        switch self {
        case .baseArena:     return "square"
        case .circularArena: return "scope"
        case .advancedArena: return "square.3.layers.3d"
        case .gridLock:      return "square.grid.2x2"
        case .bullseye:      return "target"
        case .divide:        return "rectangle.split.2x1"
        }
    }
}

protocol MapProtocol: AnyObject {
    var mapType: MapType { get }
    var spawnPoints: [SIMD3<Float>] { get }
    var spawnHeadings: [Float] { get }

    func buildScene(into rootNode: SCNNode)
    func isInBounds(_ position: SIMD3<Float>) -> Bool
    func surfaceY(at position: SIMD3<Float>) -> Float
}

extension MapProtocol {
    func surfaceY(at position: SIMD3<Float>) -> Float { return 0.0 }
}
