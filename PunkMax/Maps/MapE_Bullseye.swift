import SceneKit
import UIKit
import simd

/// Map E — Bullseye
/// 140×140 outer frame with a 42×42 inner void kill zone at center.
/// Players orbit the void; entering it is instant death.
final class MapE_Bullseye: MapProtocol {
    let mapType: MapType = .bullseye

    // Spawn mid-frame on each side, facing tangentially (clockwise orbit)
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(-50, 0,   0),  // West side
        SIMD3<Float>(  0, 0, -50),  // North side
        SIMD3<Float>( 50, 0,   0),  // East side
        SIMD3<Float>(  0, 0,  50),  // South side
    ]
    let spawnHeadings: [Float] = [
        0,              // West → face +Z (south)
        -Float.pi / 2,  // North → face -X (west)
        Float.pi,       // East → face -Z (north)
        Float.pi / 2,   // South → face +X (east)
    ]

    private let outerHalf: Float = 70
    private let innerHalf: Float = 21

    // MARK: - MapProtocol

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let m = Constants.playerRadius + 0.1
        let x = position.x, z = position.z
        guard abs(x) < outerHalf - m && abs(z) < outerHalf - m else { return false }
        // Inner void is a kill zone
        if abs(x) < innerHalf + m && abs(z) < innerHalf + m { return false }
        return true
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildOuterWalls(into: rootNode)
        buildInnerVoid(into: rootNode)
        buildGridOverlay(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.06
        floorGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.0, green: 0.05, blue: 0.1, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - Outer walls

    private func buildOuterWalls(into root: SCNNode) {
        let size = outerHalf * 2
        let wallConfigs: [(Float, Float, Float, Float)] = [
            // (x, z, eulerY, length)
            (0,  outerHalf,  0,        size),  // South
            (0, -outerHalf,  0,        size),  // North
            ( outerHalf, 0,  .pi / 2,  size),  // East
            (-outerHalf, 0,  .pi / 2,  size),  // West
        ]
        for (x, z, ey, len) in wallConfigs {
            let wallGeo = SCNBox(width: CGFloat(len), height: CGFloat(Constants.wallHeight),
                                 length: CGFloat(Constants.wallThickness), chamferRadius: 0)
            applyWallMaterial(to: wallGeo, color: UIColor(red: 0.0, green: 0.7, blue: 1.0, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(x, Constants.wallHeight / 2, z)
            wallNode.eulerAngles.y = ey
            root.addChildNode(wallNode)
        }
    }

    // MARK: - Inner void

    private func buildInnerVoid(into root: SCNNode) {
        let voidSize = innerHalf * 2

        // Dark recessed floor panel for the void
        let pitGeo = SCNBox(width: CGFloat(voidSize), height: 0.5, length: CGFloat(voidSize), chamferRadius: 0)
        let pitMat = SCNMaterial()
        pitMat.diffuse.contents = UIColor(red: 0.15, green: 0.0, blue: 0.0, alpha: 1)
        pitMat.emission.contents = UIColor(red: 0.4, green: 0.0, blue: 0.0, alpha: 0.5)
        pitGeo.firstMaterial = pitMat
        let pitNode = SCNNode(geometry: pitGeo)
        pitNode.position = SCNVector3(0, -0.4, 0)
        root.addChildNode(pitNode)

        // 4 inner void walls (glowing orange/red danger signal)
        let wallConfigs: [(Float, Float, Float, Float)] = [
            (0,  innerHalf,  0,        voidSize),  // South inner wall
            (0, -innerHalf,  0,        voidSize),  // North inner wall
            ( innerHalf, 0,  .pi / 2,  voidSize),  // East inner wall
            (-innerHalf, 0,  .pi / 2,  voidSize),  // West inner wall
        ]
        for (x, z, ey, len) in wallConfigs {
            let wallGeo = SCNBox(width: CGFloat(len), height: CGFloat(Constants.wallHeight),
                                 length: CGFloat(Constants.wallThickness), chamferRadius: 0)
            applyWallMaterial(to: wallGeo, color: UIColor(red: 1.0, green: 0.3, blue: 0.0, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(x, Constants.wallHeight / 2, z)
            wallNode.eulerAngles.y = ey
            root.addChildNode(wallNode)
        }

        // Corner danger markers
        for (sx, sz): (Float, Float) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] {
            let markerGeo = SCNBox(width: 2, height: CGFloat(Constants.wallHeight + 2), length: 2, chamferRadius: 0.2)
            let markerMat = SCNMaterial()
            markerMat.diffuse.contents = UIColor(red: 0.3, green: 0.0, blue: 0.0, alpha: 1)
            markerMat.emission.contents = UIColor(red: 1.0, green: 0.2, blue: 0.0, alpha: 1.0)
            markerGeo.firstMaterial = markerMat
            let markerNode = SCNNode(geometry: markerGeo)
            markerNode.position = SCNVector3(sx * innerHalf, (Constants.wallHeight + 2) / 2, sz * innerHalf)
            root.addChildNode(markerNode)
        }
    }

    // MARK: - Grid overlay on playable frame

    private func buildGridOverlay(into root: SCNNode) {
        let color = UIColor(red: 0.0, green: 0.5, blue: 0.8, alpha: 0.15)
        let step: Float = 14
        var offset: Float = -outerHalf
        while offset <= outerHalf {
            // Skip lines inside the void
            addLine(from: SCNVector3(offset, 0.02, -outerHalf),
                    to:   SCNVector3(offset, 0.02,  outerHalf),
                    color: color, parent: root)
            addLine(from: SCNVector3(-outerHalf, 0.02, offset),
                    to:   SCNVector3( outerHalf, 0.02, offset),
                    color: color, parent: root)
            offset += step
        }
    }

    private func addLine(from: SCNVector3, to: SCNVector3, color: UIColor, parent: SCNNode) {
        let source = SCNGeometrySource(vertices: [from, to])
        let element = SCNGeometryElement(indices: [Int32(0), Int32(1)], primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        parent.addChildNode(SCNNode(geometry: geo))
    }

    private func applyWallMaterial(to geometry: SCNGeometry, color: UIColor) {
        let mat = SCNMaterial()
        mat.diffuse.contents = color.withAlphaComponent(0.4)
        mat.emission.contents = color
        mat.transparency = 0.5
        mat.isDoubleSided = true
        geometry.firstMaterial = mat
    }
}
