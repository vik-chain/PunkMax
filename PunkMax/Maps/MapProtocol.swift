import SceneKit
import simd

enum MapType: String, CaseIterable, Codable, Identifiable, Equatable {
    case baseArena     = "Base Arena"
    case circularArena = "Circular Arena"
    case advancedArena = "Advanced Arena"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var description: String {
        switch self {
        case .baseArena:     return "Classic square grid. No obstacles."
        case .circularArena: return "Circular boundary. No corners to exploit."
        case .advancedArena: return "Platforms, ramps, and obstacles."
        }
    }

    var iconName: String {
        switch self {
        case .baseArena:     return "square"
        case .circularArena: return "circle"
        case .advancedArena: return "square.3.layers.3d"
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
