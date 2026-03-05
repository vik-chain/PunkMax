import SceneKit
import UIKit
import simd

/// Map B — Circle Arena
/// 136-unit diameter circular play area. 24 wall segments approximate the boundary.
/// Players spawn on cardinal axes all facing center.
final class MapB_IrisArena: MapProtocol {
    let mapType: MapType = .circularArena

    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0, 0, -52),  // North
        SIMD3<Float>(  0, 0,  52),  // South
        SIMD3<Float>( 52, 0,   0),  // East
        SIMD3<Float>(-52, 0,   0),  // West
    ]
    let spawnHeadings: [Float] = [
        0,              // North → face +Z (toward center)
        Float.pi,       // South → face -Z (toward center)
        -Float.pi / 2,  // East  → face -X (toward center)
        Float.pi / 2,   // West  → face +X (toward center)
    ]

    private let radius: Float = 68.0

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let dist = simd_length(SIMD2<Float>(position.x, position.z))
        return dist < radius - Constants.playerRadius - 0.1
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildCircularWalls(into: rootNode)
        buildGridLines(into: rootNode)
    }

    // MARK: - Floor (cylinder for circular footprint)

    private func buildFloor(into root: SCNNode) {
        let geo = SCNCylinder(radius: CGFloat(radius), height: 0.4)
        let mat = SCNMaterial()
        mat.diffuse.contents  = UIColor(red: 0.03, green: 0.05, blue: 0.10, alpha: 1.0)
        mat.emission.contents = UIColor(red: 0.02, green: 0.04, blue: 0.08, alpha: 1.0)
        mat.isDoubleSided = true
        geo.firstMaterial = mat
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(0, -0.2, 0)
        root.addChildNode(node)
    }

    // MARK: - 24 wall segments approximating circle perimeter

    private func buildCircularWalls(into root: SCNNode) {
        let segmentCount = 24
        let segmentAngle = Float.pi * 2.0 / Float(segmentCount)
        // Segment chord length + small overlap to eliminate gaps
        let segmentLength = 2.0 * radius * sin(segmentAngle / 2.0) + 0.5
        let wallColor = UIColor(red: 0.0, green: 0.5, blue: 1.0, alpha: 0.5)
        let emitColor = UIColor(red: 0.0, green: 0.4, blue: 1.0, alpha: 1.0)

        for i in 0..<segmentCount {
            let theta = Float(i) * segmentAngle
            let x = radius * sin(theta)
            let z = radius * cos(theta)

            let geo = SCNBox(width: CGFloat(segmentLength),
                             height: CGFloat(Constants.wallHeight),
                             length: CGFloat(Constants.wallThickness),
                             chamferRadius: 0)
            let mat = SCNMaterial()
            mat.diffuse.contents  = wallColor
            mat.emission.contents = emitColor
            mat.transparency = 0.45
            mat.isDoubleSided = true
            geo.firstMaterial = mat

            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(x, Constants.wallHeight / 2, z)
            node.eulerAngles.y = theta + Float.pi / 2
            root.addChildNode(node)
        }
    }

    // MARK: - Subtle grid lines

    private func buildGridLines(into root: SCNNode) {
        let color = UIColor(red: 0.0, green: 0.3, blue: 0.6, alpha: 0.15)
        let step: Float = 20.0
        var offset: Float = -radius
        while offset <= radius {
            addLine(from: SIMD3<Float>(offset, 0.01, -radius),
                    to:   SIMD3<Float>(offset, 0.01,  radius),
                    color: color, parent: root)
            addLine(from: SIMD3<Float>(-radius, 0.01, offset),
                    to:   SIMD3<Float>( radius, 0.01, offset),
                    color: color, parent: root)
            offset += step
        }
    }

    private func addLine(from a: SIMD3<Float>, to b: SIMD3<Float>, color: UIColor, parent: SCNNode) {
        let source  = SCNGeometrySource(vertices: [SCNVector3(a.x, a.y, a.z), SCNVector3(b.x, b.y, b.z)])
        let element = SCNGeometryElement(indices: [Int32(0), Int32(1)], primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        parent.addChildNode(SCNNode(geometry: geo))
    }
}
