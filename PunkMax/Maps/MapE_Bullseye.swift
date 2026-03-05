import SceneKit
import UIKit
import simd

/// Map E — Gauntlet
/// 140×140 outer arena with a concentric inner square at ±35, each wall split by 24-unit gaps.
/// Players spawn near center and must navigate outward through the inner ring gaps.
final class MapE_Bullseye: MapProtocol {
    let mapType: MapType = .bullseye

    // Spawn just inside the inner ring, facing outward
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0, 0, -12),  // North of center → face south
        SIMD3<Float>(  0, 0,  12),  // South of center → face north
        SIMD3<Float>(-12, 0,   0),  // West of center  → face east
        SIMD3<Float>( 12, 0,   0),  // East of center  → face west
    ]
    let spawnHeadings: [Float] = [
        0,              // North pos → face +Z (south)
        Float.pi,       // South pos → face -Z (north)
        Float.pi / 2,   // West pos  → face +X (east)
        -Float.pi / 2,  // East pos  → face -X (west)
    ]

    private let outerHalf: Float = 70.0
    private let innerHalf: Float = 35.0
    private let gapHalf: Float = 12.0  // gap half-width = 12 → 24-unit gap

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin = Constants.playerRadius + 0.1
        return abs(position.x) < outerHalf - margin && abs(position.z) < outerHalf - margin
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildOuterWalls(into: rootNode)
        buildInnerRing(into: rootNode)
        buildGridLines(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.05
        floorGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - Outer boundary walls (4 sides)

    private func buildOuterWalls(into root: SCNNode) {
        let size = outerHalf * 2
        let wallColor = UIColor(red: 0.0, green: 0.5, blue: 0.9, alpha: 0.5)
        let emitColor = UIColor(red: 0.0, green: 0.3, blue: 0.8, alpha: 1.0)

        let configs: [(Float, Float, Float, Float)] = [
            (0,  outerHalf,  0,       size),
            (0, -outerHalf,  0,       size),
            ( outerHalf, 0,  .pi / 2, size),
            (-outerHalf, 0,  .pi / 2, size),
        ]
        for (x, z, ey, len) in configs {
            addWall(x: x, z: z, eulerY: ey, width: len, depth: Constants.wallThickness,
                    wallColor: wallColor, emitColor: emitColor, into: root)
        }
    }

    // MARK: - Inner concentric square ring at ±35, split with 24-unit gaps

    private func buildInnerRing(into root: SCNNode) {
        let wallColor = UIColor(red: 1.0, green: 0.0, blue: 0.8, alpha: 0.55)
        let emitColor = UIColor(red: 1.0, green: 0.0, blue: 0.7, alpha: 1.0)

        // Each side of the inner square is split into two segments with a gap at center.
        // Segment length = innerHalf - gapHalf = 35 - 12 = 23
        // Segment center offset = (innerHalf + gapHalf) / 2 = 47/2 = 23.5
        let segLen = innerHalf - gapHalf          // 23
        let segCenter = (innerHalf + gapHalf) / 2 // 23.5

        // North inner wall (z = -innerHalf): x∈[-35,-12] and x∈[12,35]
        addWall(x: -segCenter, z: -innerHalf, eulerY: 0,
                width: segLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)
        addWall(x:  segCenter, z: -innerHalf, eulerY: 0,
                width: segLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)

        // South inner wall (z = +innerHalf): x∈[-35,-12] and x∈[12,35]
        addWall(x: -segCenter, z:  innerHalf, eulerY: 0,
                width: segLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)
        addWall(x:  segCenter, z:  innerHalf, eulerY: 0,
                width: segLen, depth: Constants.wallThickness,
                wallColor: wallColor, emitColor: emitColor, into: root)

        // West inner wall (x = -innerHalf): z∈[-35,-12] and z∈[12,35]
        addWall(x: -innerHalf, z: -segCenter, eulerY: 0,
                width: Constants.wallThickness, depth: segLen,
                wallColor: wallColor, emitColor: emitColor, into: root)
        addWall(x: -innerHalf, z:  segCenter, eulerY: 0,
                width: Constants.wallThickness, depth: segLen,
                wallColor: wallColor, emitColor: emitColor, into: root)

        // East inner wall (x = +innerHalf): z∈[-35,-12] and z∈[12,35]
        addWall(x:  innerHalf, z: -segCenter, eulerY: 0,
                width: Constants.wallThickness, depth: segLen,
                wallColor: wallColor, emitColor: emitColor, into: root)
        addWall(x:  innerHalf, z:  segCenter, eulerY: 0,
                width: Constants.wallThickness, depth: segLen,
                wallColor: wallColor, emitColor: emitColor, into: root)
    }

    // MARK: - Grid lines

    private func buildGridLines(into root: SCNNode) {
        let color = UIColor(red: 0.0, green: 0.4, blue: 0.7, alpha: 0.12)
        let step: Float = 20.0
        var offset: Float = -outerHalf
        while offset <= outerHalf {
            addLine(from: SIMD3<Float>(offset, 0.01, -outerHalf),
                    to:   SIMD3<Float>(offset, 0.01,  outerHalf),
                    color: color, parent: root)
            addLine(from: SIMD3<Float>(-outerHalf, 0.01, offset),
                    to:   SIMD3<Float>( outerHalf, 0.01, offset),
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
