import SceneKit
import UIKit
import simd

/// Map F — Archipelago
/// 5 platform islands in a void. Center island 34×34, four outer 22×22 islands at ±47 on X and Z.
/// Gap between center and outer island edges is ~19 units — jumpable with boost or approach angle.
/// No boundary walls; the void kills instantly on landing.
final class MapF_Divide: MapProtocol {
    let mapType: MapType = .divide

    // Spawn at center island facing outward toward each outer island
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0, 0, -10),  // Center, toward North island
        SIMD3<Float>(  0, 0,  10),  // Center, toward South island
        SIMD3<Float>(-10, 0,   0),  // Center, toward West island
        SIMD3<Float>( 10, 0,   0),  // Center, toward East island
    ]
    let spawnHeadings: [Float] = [
        Float.pi,       // North pos → face -Z (toward N island)
        0,              // South pos → face +Z (toward S island)
        -Float.pi / 2,  // West  pos → face -X (toward W island)
        Float.pi / 2,   // East  pos → face +X (toward E island)
    ]

    // Island dimensions
    private let centerHalf: Float = 17.0   // center island 34×34
    private let outerHalf: Float  = 11.0   // outer islands 22×22
    private let outerDist: Float  = 47.0   // distance from origin to outer island center

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let x = position.x, z = position.z
        // Center island 34×34
        if abs(x) < centerHalf && abs(z) < centerHalf { return true }
        // North island: centered at (0, 0, -outerDist)
        if abs(x) < outerHalf && abs(z + outerDist) < outerHalf { return true }
        // South island: centered at (0, 0, +outerDist)
        if abs(x) < outerHalf && abs(z - outerDist) < outerHalf { return true }
        // East island: centered at (+outerDist, 0, 0)
        if abs(x - outerDist) < outerHalf && abs(z) < outerHalf { return true }
        // West island: centered at (-outerDist, 0, 0)
        if abs(x + outerDist) < outerHalf && abs(z) < outerHalf { return true }
        return false
    }

    func buildScene(into rootNode: SCNNode) {
        buildVoidFloor(into: rootNode)
        buildCenterIsland(into: rootNode)
        buildOuterIslands(into: rootNode)
    }

    // MARK: - Void floor (danger signal)

    private func buildVoidFloor(into root: SCNNode) {
        let geo = SCNFloor()
        geo.reflectivity = 0.02
        let mat = SCNMaterial()
        mat.diffuse.contents  = UIColor(red: 0.06, green: 0.0, blue: 0.0, alpha: 1.0)
        mat.emission.contents = UIColor(red: 0.12, green: 0.0, blue: 0.0, alpha: 0.4)
        geo.firstMaterial = mat
        root.addChildNode(SCNNode(geometry: geo))
    }

    // MARK: - Center island

    private func buildCenterIsland(into root: SCNNode) {
        let size = centerHalf * 2
        let geo = SCNBox(width: CGFloat(size), height: 0.5, length: CGFloat(size), chamferRadius: 0.1)
        let mat = SCNMaterial()
        mat.diffuse.contents  = UIColor(red: 0.04, green: 0.07, blue: 0.12, alpha: 1.0)
        mat.emission.contents = UIColor(red: 0.0, green: 0.5, blue: 1.0, alpha: 0.3)
        geo.firstMaterial = mat
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(0, 0.25, 0)
        root.addChildNode(node)

        // Glowing edge strips on center island
        addEdgeGlow(cx: 0, cz: 0, halfW: centerHalf, halfD: centerHalf, into: root)

        // Grid lines on center island
        let gridColor = UIColor(red: 0.0, green: 0.5, blue: 0.8, alpha: 0.2)
        for offset: Float in [-centerHalf / 2, 0, centerHalf / 2] {
            addLine(from: SIMD3<Float>(offset, 0.3, -centerHalf),
                    to:   SIMD3<Float>(offset, 0.3,  centerHalf),
                    color: gridColor, parent: root)
            addLine(from: SIMD3<Float>(-centerHalf, 0.3, offset),
                    to:   SIMD3<Float>( centerHalf, 0.3, offset),
                    color: gridColor, parent: root)
        }
    }

    // MARK: - 4 outer islands

    private func buildOuterIslands(into root: SCNNode) {
        let positions: [(Float, Float, Float)] = [
            // (cx, cz, arrow heading — direction from island toward center)
            (0, -outerDist, 0),              // North island → arrow faces +Z (toward center)
            (0,  outerDist, Float.pi),        // South island → arrow faces -Z
            ( outerDist, 0, -Float.pi / 2),  // East island  → arrow faces -X
            (-outerDist, 0,  Float.pi / 2),  // West island  → arrow faces +X
        ]
        let size = outerHalf * 2
        for (cx, cz, _) in positions {
            let geo = SCNBox(width: CGFloat(size), height: 0.5, length: CGFloat(size), chamferRadius: 0.1)
            let mat = SCNMaterial()
            mat.diffuse.contents  = UIColor(red: 0.04, green: 0.06, blue: 0.10, alpha: 1.0)
            mat.emission.contents = UIColor(red: 0.0, green: 0.4, blue: 0.8, alpha: 0.25)
            geo.firstMaterial = mat
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(cx, 0.25, cz)
            root.addChildNode(node)

            // Glowing edge strips
            addEdgeGlow(cx: cx, cz: cz, halfW: outerHalf, halfD: outerHalf, into: root)
        }
    }

    // MARK: - Edge glow strips (4 sides of a platform)

    private func addEdgeGlow(cx: Float, cz: Float, halfW: Float, halfD: Float, into root: SCNNode) {
        let glowColor = UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 1.0)
        let thickness: Float = 0.3
        let h: Float = 0.35

        // North/South strips (along X axis)
        for sz: Float in [-1, 1] {
            let geo = SCNBox(width: CGFloat(halfW * 2), height: CGFloat(h), length: CGFloat(thickness), chamferRadius: 0)
            let mat = SCNMaterial()
            mat.diffuse.contents  = glowColor
            mat.emission.contents = glowColor
            geo.firstMaterial = mat
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(cx, 0.5 + h / 2, cz + sz * halfD)
            root.addChildNode(node)
        }
        // East/West strips (along Z axis)
        for sx: Float in [-1, 1] {
            let geo = SCNBox(width: CGFloat(thickness), height: CGFloat(h), length: CGFloat(halfD * 2), chamferRadius: 0)
            let mat = SCNMaterial()
            mat.diffuse.contents  = glowColor
            mat.emission.contents = glowColor
            geo.firstMaterial = mat
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(cx + sx * halfW, 0.5 + h / 2, cz)
            root.addChildNode(node)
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
