import SceneKit
import UIKit
import simd

/// Map D — Cross Arena
/// 140×140 square arena with interior cross walls split by 24-unit gaps.
/// Four quadrants connected through the center openings.
final class MapD_GridLock: MapProtocol {
    let mapType: MapType = .gridLock

    // One per quadrant, facing toward center diagonally
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(-45, 0, -45),  // NW
        SIMD3<Float>( 45, 0, -45),  // NE
        SIMD3<Float>( 45, 0,  45),  // SE
        SIMD3<Float>(-45, 0,  45),  // SW
    ]
    let spawnHeadings: [Float] = [
        Float.pi / 4,         // NW → face SE (toward center)
        -Float.pi / 4,        // NE → face SW (toward center)
        -3 * Float.pi / 4,   // SE → face NW (toward center)
        3 * Float.pi / 4,    // SW → face NE (toward center)
    ]

    private let arenaHalf: Float = 70.0
    private let gapHalf: Float = 12.0  // gap from -12 to +12 = 24 units

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin = Constants.playerRadius + 0.1
        return abs(position.x) < arenaHalf - margin && abs(position.z) < arenaHalf - margin
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildOuterWalls(into: rootNode)
        buildCrossWalls(into: rootNode)
        buildGridLines(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.04
        floorGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.03, green: 0.02, blue: 0.06, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - Outer boundary walls (4 sides)

    private func buildOuterWalls(into root: SCNNode) {
        let size = arenaHalf * 2
        let wallColor = UIColor(red: 0.0, green: 0.5, blue: 0.9, alpha: 0.5)
        let emitColor = UIColor(red: 0.0, green: 0.3, blue: 0.8, alpha: 1.0)

        let configs: [(Float, Float, Float, Float)] = [
            // (x, z, eulerY, length)
            (0,  arenaHalf,  0,        size),  // South wall
            (0, -arenaHalf,  0,        size),  // North wall
            ( arenaHalf, 0,  .pi / 2,  size),  // East wall
            (-arenaHalf, 0,  .pi / 2,  size),  // West wall
        ]
        for (x, z, ey, len) in configs {
            addWall(x: x, z: z, eulerY: ey, width: len, depth: Constants.wallThickness,
                    wallColor: wallColor, emitColor: emitColor, into: root)
        }
    }

    // MARK: - Interior cross walls (4 segments with 24-unit gap at center)

    private func buildCrossWalls(into root: SCNNode) {
        let wallColor = UIColor(red: 0.8, green: 0.2, blue: 1.0, alpha: 0.5)
        let emitColor = UIColor(red: 0.7, green: 0.0, blue: 1.0, alpha: 1.0)

        // N-S wall (at x=0): segments from z=-70→-12 and z=12→70
        // N segment: center z = (-arenaHalf + -gapHalf)/2 = -41, length = 58
        let nsSegLen = arenaHalf - gapHalf  // 58
        let nsCenterZ = (arenaHalf + gapHalf) / 2  // 41

        // North segment (z negative side)
        addWall(x: 0, z: -nsCenterZ, eulerY: 0,
                width: Constants.wallThickness, depth: nsSegLen,
                wallColor: wallColor, emitColor: emitColor, into: root)
        // South segment (z positive side)
        addWall(x: 0, z: nsCenterZ, eulerY: 0,
                width: Constants.wallThickness, depth: nsSegLen,
                wallColor: wallColor, emitColor: emitColor, into: root)

        // E-W wall (at z=0): segments from x=-70→-12 and x=12→70
        // West segment (x negative side)
        addWall(x: -nsCenterZ, z: 0, eulerY: 0,
                width: nsSegLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)
        // East segment (x positive side)
        addWall(x: nsCenterZ, z: 0, eulerY: 0,
                width: nsSegLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)
    }

    // MARK: - Grid lines

    private func buildGridLines(into root: SCNNode) {
        let color = UIColor(red: 0.5, green: 0.0, blue: 0.8, alpha: 0.12)
        let step: Float = 20.0
        var offset: Float = -arenaHalf
        while offset <= arenaHalf {
            addLine(from: SIMD3<Float>(offset, 0.01, -arenaHalf),
                    to:   SIMD3<Float>(offset, 0.01,  arenaHalf),
                    color: color, parent: root)
            addLine(from: SIMD3<Float>(-arenaHalf, 0.01, offset),
                    to:   SIMD3<Float>( arenaHalf, 0.01, offset),
                    color: color, parent: root)
            offset += step
        }
    }

    // MARK: - Helpers

    private func addWall(x: Float, z: Float, eulerY: Float, width: Float, depth: Float,
                         wallColor: UIColor, emitColor: UIColor, into root: SCNNode) {
        let geo = SCNBox(width: CGFloat(width), height: CGFloat(Constants.wallHeight),
                         length: CGFloat(depth), chamferRadius: 0)
        let mat = SCNMaterial()
        mat.diffuse.contents  = wallColor
        mat.emission.contents = emitColor
        mat.transparency = 0.45
        mat.isDoubleSided = true
        geo.firstMaterial = mat
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(x, Constants.wallHeight / 2, z)
        node.eulerAngles.y = eulerY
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
