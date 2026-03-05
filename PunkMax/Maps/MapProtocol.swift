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

    var displayName: String {
        switch self {
        case .baseArena:     return "Square"
        case .circularArena: return "Circle"
        case .advancedArena: return "Diamond"
        case .gridLock:      return "Cross"
        case .bullseye:      return "Gauntlet"
        case .divide:        return "Archipelago"
        }
    }

    var description: String {
        switch self {
        case .baseArena:     return "Classic square grid. No obstacles."
        case .circularArena: return "Close quarters. Circular walls, no corners."
        case .advancedArena: return "Four corners, no mercy."
        case .gridLock:      return "Four rooms, one gateway."
        case .bullseye:      return "Start inside. Break out."
        case .divide:        return "Jump or fall into the void."
        }
    }

    var iconName: String {
        switch self {
        case .baseArena:     return "square"
        case .circularArena: return "scope"
        case .advancedArena: return "diamond"
        case .gridLock:      return "plus.square"
        case .bullseye:      return "square.dashed.inset.filled"
        case .divide:        return "water.waves"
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
