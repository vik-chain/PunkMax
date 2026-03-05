import SceneKit
import UIKit
import simd

/// Map C — Diamond Arena
/// Manhattan-diamond play area (|x| + |z| < 71). Four diagonal walls connect the tips.
/// Players spawn on interior cardinal edges facing center.
final class MapC_AdvancedArena: MapProtocol {
    let mapType: MapType = .advancedArena

    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0, 0, -48),  // North interior
        SIMD3<Float>(  0, 0,  48),  // South interior
        SIMD3<Float>( 48, 0,   0),  // East interior
        SIMD3<Float>(-48, 0,   0),  // West interior
    ]
    let spawnHeadings: [Float] = [
        0,              // North → face +Z (toward center)
        Float.pi,       // South → face -Z (toward center)
        -Float.pi / 2,  // East  → face -X (toward center)
        Float.pi / 2,   // West  → face +X (toward center)
    ]

    private let diamondHalf: Float = 70.0

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        return abs(position.x) + abs(position.z) < diamondHalf - Constants.playerRadius - 0.1
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildDiamondWalls(into: rootNode)
        buildGridLines(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.05
        floorGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.03, green: 0.03, blue: 0.05, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - 4 diagonal walls connecting diamond tips

    private func buildDiamondWalls(into root: SCNNode) {
        let tip = diamondHalf
        // Distance between adjacent tips: sqrt(tip² + tip²) = tip * sqrt(2)
        let wallLength = tip * sqrt(2.0)

        // Each wall: midpoint between two adjacent tips, rotated ±45°
        // Tips: N(0,0,-70), E(70,0,0), S(0,0,70), W(-70,0,0)
        let configs: [(Float, Float, Float)] = [
            // (midX, midZ, eulerY)
            ( tip / 2, -tip / 2, -Float.pi / 4),  // NE wall: N→E
            ( tip / 2,  tip / 2,  Float.pi / 4),  // SE wall: E→S
            (-tip / 2,  tip / 2, -Float.pi / 4),  // SW wall: S→W
            (-tip / 2, -tip / 2,  Float.pi / 4),  // NW wall: W→N
        ]
        let wallColor = UIColor(red: 0.0, green: 0.6, blue: 1.0, alpha: 0.5)
        let emitColor = UIColor(red: 0.0, green: 0.4, blue: 1.0, alpha: 1.0)

        for (x, z, ey) in configs {
            let geo = SCNBox(width: CGFloat(wallLength),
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
            node.eulerAngles.y = ey
            root.addChildNode(node)
        }

        // Corner tip markers
        for (tx, tz): (Float, Float) in [(0, -tip), (tip, 0), (0, tip), (-tip, 0)] {
            let markerGeo = SCNBox(width: 2, height: CGFloat(Constants.wallHeight + 2), length: 2, chamferRadius: 0.2)
            let markerMat = SCNMaterial()
            markerMat.diffuse.contents  = UIColor(red: 0.0, green: 0.1, blue: 0.2, alpha: 1)
            markerMat.emission.contents = UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 0.8)
            markerGeo.firstMaterial = markerMat
            let markerNode = SCNNode(geometry: markerGeo)
            markerNode.position = SCNVector3(tx, (Constants.wallHeight + 2) / 2, tz)
            root.addChildNode(markerNode)
        }
    }

    // MARK: - Grid lines

    private func buildGridLines(into root: SCNNode) {
        let color = UIColor(red: 0.0, green: 0.4, blue: 0.7, alpha: 0.12)
        let step: Float = 20.0
        var offset: Float = -diamondHalf
        while offset <= diamondHalf {
            addLine(from: SIMD3<Float>(offset, 0.01, -diamondHalf),
                    to:   SIMD3<Float>(offset, 0.01,  diamondHalf),
                    color: color, parent: root)
            addLine(from: SIMD3<Float>(-diamondHalf, 0.01, offset),
                    to:   SIMD3<Float>( diamondHalf, 0.01, offset),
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
