import SceneKit
import UIKit
import simd

final class MapA_BaseArena: MapProtocol {
    let mapType: MapType = .baseArena
    let spawnPoints: [SIMD3<Float>] = Constants.spawnPoints
    let spawnHeadings: [Float] = Constants.spawnHeadings

    func buildScene(into rootNode: SCNNode) {
        let half = Constants.arenaHalf
        let size = Constants.arenaSize

        // Floor
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.05
        floorGeo.firstMaterial?.diffuse.contents = UIColor(white: 0.05, alpha: 1)
        floorGeo.firstMaterial?.roughness.contents = 0.9
        let floorNode = SCNNode(geometry: floorGeo)
        rootNode.addChildNode(floorNode)

        // Grid lines overlay
        addGridLines(to: rootNode, size: size, divisions: 20)

        // Boundary walls
        let wallConfigs: [(Float, Float, Float, Float, Float)] = [
            // x, y, z, eulerY, widthSize
            (0,          Constants.wallHeight/2,  half,  0,        size),  // North
            (0,          Constants.wallHeight/2, -half,  0,        size),  // South
            ( half,      Constants.wallHeight/2,  0,     .pi/2,    size),  // East
            (-half,      Constants.wallHeight/2,  0,     .pi/2,    size),  // West
        ]
        for (x, y, z, ey, w) in wallConfigs {
            let wallGeo = SCNBox(width: CGFloat(w), height: CGFloat(Constants.wallHeight), length: CGFloat(Constants.wallThickness), chamferRadius: 0)
            applyWallMaterial(to: wallGeo)
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(x, y, z)
            wallNode.eulerAngles.y = ey
            rootNode.addChildNode(wallNode)
        }
    }

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin: Float = Constants.playerRadius + 0.1
        let limit = Constants.arenaHalf - margin
        return abs(position.x) < limit && abs(position.z) < limit
    }

    private func addGridLines(to node: SCNNode, size: Float, divisions: Int) {
        let half = size / 2
        let step = size / Float(divisions)
        let lineColor = UIColor(red: 0, green: 0.5, blue: 0.8, alpha: 0.15)

        for i in 0...divisions {
            let offset = -half + Float(i) * step
            // Lines parallel to Z
            addLine(from: SCNVector3(offset, 0.01, -half), to: SCNVector3(offset, 0.01, half), color: lineColor, parent: node)
            // Lines parallel to X
            addLine(from: SCNVector3(-half, 0.01, offset), to: SCNVector3(half, 0.01, offset), color: lineColor, parent: node)
        }
    }

    private func addLine(from: SCNVector3, to: SCNVector3, color: UIColor, parent: SCNNode) {
        let vertices = [from, to]
        let source = SCNGeometrySource(vertices: vertices)
        let indices: [Int32] = [0, 1]
        let element = SCNGeometryElement(indices: indices, primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        geo.firstMaterial?.isDoubleSided = true
        let lineNode = SCNNode(geometry: geo)
        parent.addChildNode(lineNode)
    }

    private func applyWallMaterial(to geometry: SCNGeometry) {
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.0, green: 0.5, blue: 0.9, alpha: 0.4)
        mat.emission.contents = UIColor(red: 0.0, green: 0.3, blue: 0.8, alpha: 1.0)
        mat.transparency = 0.5
        mat.isDoubleSided = true
        geometry.firstMaterial = mat
    }
}
