import SceneKit
import UIKit
import simd

final class MapB_CircularArena: MapProtocol {
    let mapType: MapType = .circularArena
    let spawnPoints: [SIMD3<Float>] = Constants.spawnPoints
    let spawnHeadings: [Float] = Constants.spawnHeadings

    private let radius: Float = Constants.arenaHalf - 1.0

    func buildScene(into rootNode: SCNNode) {
        // Floor disc
        let floorGeo = SCNCylinder(radius: CGFloat(radius + 1), height: 0.1)
        let floorMat = SCNMaterial()
        floorMat.diffuse.contents = UIColor(white: 0.05, alpha: 1)
        floorMat.roughness.contents = 0.9
        floorGeo.firstMaterial = floorMat
        let floorNode = SCNNode(geometry: floorGeo)
        floorNode.position = SCNVector3(0, -0.05, 0)
        rootNode.addChildNode(floorNode)

        // Circular boundary wall (approximated as a ring of wall segments)
        let segments = 32
        let angleStep = (Float.pi * 2) / Float(segments)
        for i in 0..<segments {
            let angle = Float(i) * angleStep
            let x = (radius + 0.5) * sin(angle)
            let z = (radius + 0.5) * cos(angle)
            let segW = (Float.pi * 2 * radius) / Float(segments) + 0.1

            let wallGeo = SCNBox(width: CGFloat(segW), height: CGFloat(Constants.wallHeight), length: 0.4, chamferRadius: 0)
            applyWallMaterial(to: wallGeo)
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(x, Constants.wallHeight / 2, z)
            wallNode.eulerAngles.y = -angle
            rootNode.addChildNode(wallNode)
        }

        // Grid rings
        addGridRings(to: rootNode, radius: radius)
    }

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin: Float = Constants.playerRadius + 0.1
        let dx = position.x
        let dz = position.z
        return sqrt(dx * dx + dz * dz) < (radius - margin)
    }

    private func addGridRings(to node: SCNNode, radius: Float) {
        let color = UIColor(red: 0, green: 0.5, blue: 0.8, alpha: 0.12)
        let rings = 5
        for i in 1...rings {
            let r = radius * Float(i) / Float(rings)
            addCircle(radius: r, segments: 64, y: 0.01, color: color, parent: node)
        }
    }

    private func addCircle(radius: Float, segments: Int, y: Float, color: UIColor, parent: SCNNode) {
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []
        let angleStep = Float.pi * 2 / Float(segments)
        for i in 0..<segments {
            let angle = Float(i) * angleStep
            vertices.append(SCNVector3(radius * sin(angle), y, radius * cos(angle)))
            indices.append(Int32(i))
            indices.append(Int32((i + 1) % segments))
        }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        parent.addChildNode(SCNNode(geometry: geo))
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
