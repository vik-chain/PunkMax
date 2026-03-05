import SceneKit
import UIKit
import simd

/// Map B — Iris Arena
/// 140×140 square arena with an inner iris chamber and outer diagonal wing walls.
/// Players spawn at center, facing outward. Inner walls force immediate turns;
/// diagonal wings guide a spiral flow pattern.
final class MapB_IrisArena: MapProtocol {
    let mapType: MapType = .circularArena

    // Players start tight together at center, facing OUTWARD (away from center).
    // With gracePeriodOther = 0.5s and speed 22, players travel ~11 units before
    // trails become live — far enough to clear each other, close enough for crossfire.
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0, 0,  6),   // South of center → face South (outward)
        SIMD3<Float>(  6, 0,  0),   // East  of center → face East  (outward)
        SIMD3<Float>(  0, 0, -6),   // North of center → face North (outward)
        SIMD3<Float>( -6, 0,  0),   // West  of center → face West  (outward)
    ]
    let spawnHeadings: [Float] = [
        0,                 // South pos → heading 0   → forward (0,0,+1) → moves +Z (south, outward)
        Float.pi / 2,      // East  pos → heading π/2 → forward (+1,0,0) → moves +X (east,  outward)
        Float.pi,          // North pos → heading π   → forward (0,0,-1) → moves -Z (north, outward)
        -Float.pi / 2,     // West  pos → heading -π/2→ forward (-1,0,0) → moves -X (west,  outward)
    ]

    private let arenaHalf: Float = 70.0   // arena is 140×140

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildOuterWalls(into: rootNode)
        buildInnerIrisWalls(into: rootNode)
        buildDiagonalWings(into: rootNode)
        buildGridLines(into: rootNode)
    }

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin = Constants.playerRadius + 0.1
        let limit = arenaHalf - margin
        return abs(position.x) < limit && abs(position.z) < limit
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let geo = SCNPlane(width: CGFloat(arenaHalf * 2), height: CGFloat(arenaHalf * 2))
        let mat = SCNMaterial()
        mat.diffuse.contents  = UIColor(red: 0.04, green: 0.02, blue: 0.08, alpha: 1.0)
        mat.emission.contents = UIColor(red: 0.06, green: 0.02, blue: 0.12, alpha: 1.0)
        mat.isDoubleSided = true
        geo.firstMaterial = mat
        let node = SCNNode(geometry: geo)
        node.eulerAngles.x = -Float.pi / 2
        root.addChildNode(node)
    }

    // MARK: - Outer boundary walls (4 sides, standard blue glow)

    private func buildOuterWalls(into root: SCNNode) {
        let size = arenaHalf * 2
        let wallColor = UIColor(red: 0.0, green: 0.4, blue: 0.9, alpha: 0.5)
        let emitColor = UIColor(red: 0.0, green: 0.3, blue: 0.8, alpha: 1.0)

        let configs: [(Float, Float, Float, Float)] = [
            // x, z, rotY, length along which axis
            (0,  arenaHalf, 0,       size),  // North wall
            (0, -arenaHalf, 0,       size),  // South wall
            ( arenaHalf, 0, Float.pi / 2, size),  // East wall
            (-arenaHalf, 0, Float.pi / 2, size),  // West wall
        ]
        for (x, z, rotY, len) in configs {
            addWall(x: x, z: z, rotY: rotY, width: len, wallColor: wallColor, emitColor: emitColor, into: root)
        }
    }

    // MARK: - Inner iris: 4 walls forming a square chamber at ±28, 32 units wide

    private func buildInnerIrisWalls(into root: SCNNode) {
        let irisOffset: Float = 28.0
        let irisWidth: Float  = 32.0
        let irisColor = UIColor(red: 0.9, green: 0.1, blue: 0.6, alpha: 0.55)
        let irisEmit  = UIColor(red: 1.0, green: 0.0, blue: 0.7, alpha: 1.0)

        // N/S inner walls (parallel to X axis)
        addWall(x: 0, z:  irisOffset, rotY: 0, width: irisWidth, wallColor: irisColor, emitColor: irisEmit, into: root)
        addWall(x: 0, z: -irisOffset, rotY: 0, width: irisWidth, wallColor: irisColor, emitColor: irisEmit, into: root)
        // E/W inner walls (parallel to Z axis)
        addWall(x:  irisOffset, z: 0, rotY: Float.pi / 2, width: irisWidth, wallColor: irisColor, emitColor: irisEmit, into: root)
        addWall(x: -irisOffset, z: 0, rotY: Float.pi / 2, width: irisWidth, wallColor: irisColor, emitColor: irisEmit, into: root)
    }

    // MARK: - Outer diagonal wings (4 walls at 45°, alternating cyan/yellow)

    private func buildDiagonalWings(into root: SCNNode) {
        let wingOffset: Float = 52.0
        let wingLength: Float = 50.0
        let colors: [(UIColor, UIColor)] = [
            (UIColor(red: 0.0, green: 0.9, blue: 1.0, alpha: 0.55), UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 1.0)),  // cyan
            (UIColor(red: 1.0, green: 0.85, blue: 0.0, alpha: 0.55), UIColor(red: 1.0, green: 0.9, blue: 0.0, alpha: 1.0)),  // yellow
            (UIColor(red: 0.0, green: 0.9, blue: 1.0, alpha: 0.55), UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 1.0)),  // cyan
            (UIColor(red: 1.0, green: 0.85, blue: 0.0, alpha: 0.55), UIColor(red: 1.0, green: 0.9, blue: 0.0, alpha: 1.0)),  // yellow
        ]

        let positions: [(Float, Float, Float)] = [
            // x, z, rotY (45° diagonals)
            ( wingOffset,  wingOffset, Float.pi / 4),
            (-wingOffset,  wingOffset, -Float.pi / 4),
            (-wingOffset, -wingOffset, Float.pi / 4),
            ( wingOffset, -wingOffset, -Float.pi / 4),
        ]

        for (i, (x, z, rot)) in positions.enumerated() {
            let (wall, emit) = colors[i]
            addWall(x: x, z: z, rotY: rot, width: wingLength, wallColor: wall, emitColor: emit, into: root)
        }
    }

    // MARK: - Subtle grid lines

    private func buildGridLines(into root: SCNNode) {
        let color = UIColor(red: 0.3, green: 0.0, blue: 0.5, alpha: 0.18)
        let step: Float = 20.0
        var x: Float = -arenaHalf
        while x <= arenaHalf {
            addLine(from: SIMD3<Float>(x, 0.01, -arenaHalf),
                    to:   SIMD3<Float>(x, 0.01,  arenaHalf),
                    color: color, parent: root)
            x += step
        }
        var z: Float = -arenaHalf
        while z <= arenaHalf {
            addLine(from: SIMD3<Float>(-arenaHalf, 0.01, z),
                    to:   SIMD3<Float>( arenaHalf, 0.01, z),
                    color: color, parent: root)
            z += step
        }
    }

    // MARK: - Shared helpers

    private func addWall(x: Float, z: Float, rotY: Float, width: Float,
                         wallColor: UIColor, emitColor: UIColor, into root: SCNNode) {
        let geo = SCNBox(width: CGFloat(width), height: CGFloat(Constants.wallHeight),
                         length: CGFloat(Constants.wallThickness), chamferRadius: 0)
        let mat = SCNMaterial()
        mat.diffuse.contents  = wallColor
        mat.emission.contents = emitColor
        mat.transparency = 0.45
        mat.isDoubleSided = true
        geo.firstMaterial = mat
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(x, Constants.wallHeight / 2, z)
        node.eulerAngles.y = rotY
        root.addChildNode(node)
    }

    private func addLine(from a: SIMD3<Float>, to b: SIMD3<Float>, color: UIColor, parent: SCNNode) {
        let source  = SCNGeometrySource(vertices: [SCNVector3(a.x, a.y, a.z), SCNVector3(b.x, b.y, b.z)])
        let element = SCNGeometryElement(indices: [Int32(0), Int32(1)], primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        parent.addChildNode(SCNNode(geometry: geo))
    }
}
