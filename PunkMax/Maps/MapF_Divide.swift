import SceneKit
import UIKit
import simd

/// Map F — Divide
/// 160×160 arena split by a central divider with a 50-unit gap.
/// Left side (cyan), right side (magenta), divider (yellow).
final class MapF_Divide: MapProtocol {
    let mapType: MapType = .divide

    // 2 players per side, facing inward toward gap
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(-55, 0, -30),  // Left/North
        SIMD3<Float>(-55, 0,  30),  // Left/South
        SIMD3<Float>( 55, 0, -30),  // Right/North
        SIMD3<Float>( 55, 0,  30),  // Right/South
    ]
    let spawnHeadings: [Float] = [
        Float.pi / 2,    // Left/North → face East (+X)
        Float.pi / 2,    // Left/South → face East (+X)
        -Float.pi / 2,   // Right/North → face West (-X)
        -Float.pi / 2,   // Right/South → face West (-X)
    ]

    private let outerHalf: Float = 80
    // Divider: 6 wide (x ∈ [-3,3]), two segments:
    //   North: z ∈ [-70, -25]
    //   South: z ∈ [25, 70]
    private let dividerHalfX: Float = 3
    private let dividerNorthEnd: Float = -25
    private let dividerSouthStart: Float = 25
    private let dividerExtent: Float = 70   // z ∈ [-70, -25] and [25, 70]

    // MARK: - MapProtocol

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let m = Constants.playerRadius + 0.1
        let x = position.x, z = position.z
        guard abs(x) < outerHalf - m && abs(z) < outerHalf - m else { return false }
        // North divider segment: z ∈ [-70, -25], x ∈ [-3, 3]
        if abs(x) < dividerHalfX + m && z < dividerNorthEnd + m && z > -dividerExtent - m { return false }
        // South divider segment: z ∈ [25, 70], x ∈ [-3, 3]
        if abs(x) < dividerHalfX + m && z > dividerSouthStart - m && z < dividerExtent + m { return false }
        return true
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildOuterWalls(into: rootNode)
        buildDividerWalls(into: rootNode)
        buildGridOverlay(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        // Left half floor (cyan tint)
        let leftGeo = SCNBox(width: CGFloat(outerHalf), height: 0.2,
                             length: CGFloat(outerHalf * 2), chamferRadius: 0)
        let leftMat = SCNMaterial()
        leftMat.diffuse.contents = UIColor(red: 0.0, green: 0.04, blue: 0.1, alpha: 1)
        leftGeo.firstMaterial = leftMat
        let leftNode = SCNNode(geometry: leftGeo)
        leftNode.position = SCNVector3(-outerHalf / 2, 0.1, 0)
        root.addChildNode(leftNode)

        // Right half floor (magenta tint)
        let rightGeo = SCNBox(width: CGFloat(outerHalf), height: 0.2,
                              length: CGFloat(outerHalf * 2), chamferRadius: 0)
        let rightMat = SCNMaterial()
        rightMat.diffuse.contents = UIColor(red: 0.08, green: 0.0, blue: 0.08, alpha: 1)
        rightGeo.firstMaterial = rightMat
        let rightNode = SCNNode(geometry: rightGeo)
        rightNode.position = SCNVector3(outerHalf / 2, 0.1, 0)
        root.addChildNode(rightNode)

        // Base floor
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.04
        floorGeo.firstMaterial?.diffuse.contents = UIColor(white: 0.02, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - Outer boundary walls

    private func buildOuterWalls(into root: SCNNode) {
        let size = outerHalf * 2
        // Top/Bottom walls (along X axis)
        for sign: Float in [-1, 1] {
            // North wall (z = -80) and South wall (z = +80)
            let wallGeo = SCNBox(width: CGFloat(size), height: CGFloat(Constants.wallHeight),
                                 length: CGFloat(Constants.wallThickness), chamferRadius: 0)
            applyWallMaterial(to: wallGeo, color: UIColor(red: 0.0, green: 0.7, blue: 1.0, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(0, Constants.wallHeight / 2, sign * outerHalf)
            root.addChildNode(wallNode)
        }
        // Left wall (x = -80): cyan
        let leftWallGeo = SCNBox(width: CGFloat(Constants.wallThickness), height: CGFloat(Constants.wallHeight),
                                  length: CGFloat(size), chamferRadius: 0)
        applyWallMaterial(to: leftWallGeo, color: UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 1.0))
        let leftWallNode = SCNNode(geometry: leftWallGeo)
        leftWallNode.position = SCNVector3(-outerHalf, Constants.wallHeight / 2, 0)
        root.addChildNode(leftWallNode)

        // Right wall (x = +80): magenta
        let rightWallGeo = SCNBox(width: CGFloat(Constants.wallThickness), height: CGFloat(Constants.wallHeight),
                                   length: CGFloat(size), chamferRadius: 0)
        applyWallMaterial(to: rightWallGeo, color: UIColor(red: 1.0, green: 0.1, blue: 0.8, alpha: 1.0))
        let rightWallNode = SCNNode(geometry: rightWallGeo)
        rightWallNode.position = SCNVector3(outerHalf, Constants.wallHeight / 2, 0)
        root.addChildNode(rightWallNode)
    }

    // MARK: - Central divider walls

    private func buildDividerWalls(into root: SCNNode) {
        // North segment: center at z = (-70 + -25) / 2 = -47.5, length = 45
        // South segment: center at z = (25 + 70) / 2 = 47.5, length = 45
        let segmentLength: Float = dividerExtent - dividerSouthStart   // 70 - 25 = 45
        let dividerWidth: Float = dividerHalfX * 2   // 6 units

        for (centerZ, _): (Float, Float) in [(-47.5, 0.0), (47.5, 0.0)] {
            let wallGeo = SCNBox(width: CGFloat(dividerWidth),
                                 height: CGFloat(Constants.wallHeight),
                                 length: CGFloat(segmentLength), chamferRadius: 0)
            applyWallMaterial(to: wallGeo, color: UIColor(red: 1.0, green: 0.95, blue: 0.3, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(0, Constants.wallHeight / 2, centerZ)
            root.addChildNode(wallNode)

            // Glow strip on top of divider
            let glowGeo = SCNBox(width: CGFloat(dividerWidth * 0.5), height: 0.2,
                                 length: CGFloat(segmentLength), chamferRadius: 0)
            let glowMat = SCNMaterial()
            glowMat.diffuse.contents = UIColor(red: 1.0, green: 1.0, blue: 0.4, alpha: 1.0)
            glowMat.emission.contents = UIColor(red: 1.0, green: 0.95, blue: 0.3, alpha: 1.0)
            glowGeo.firstMaterial = glowMat
            let glowNode = SCNNode(geometry: glowGeo)
            glowNode.position = SCNVector3(0, Constants.wallHeight + 0.1, centerZ)
            root.addChildNode(glowNode)
        }
    }

    // MARK: - Grid overlay

    private func buildGridOverlay(into root: SCNNode) {
        let cyanColor = UIColor(red: 0.0, green: 0.5, blue: 0.8, alpha: 0.12)
        let magentaColor = UIColor(red: 0.8, green: 0.0, blue: 0.5, alpha: 0.12)
        let step: Float = 16

        var z: Float = -outerHalf
        while z <= outerHalf {
            // Left side cyan grid
            addLine(from: SCNVector3(-outerHalf, 0.02, z), to: SCNVector3(0, 0.02, z), color: cyanColor, parent: root)
            // Right side magenta grid
            addLine(from: SCNVector3(0, 0.02, z), to: SCNVector3(outerHalf, 0.02, z), color: magentaColor, parent: root)
            z += step
        }
        var x: Float = -outerHalf
        while x <= outerHalf {
            let color = x < 0 ? cyanColor : magentaColor
            addLine(from: SCNVector3(x, 0.02, -outerHalf), to: SCNVector3(x, 0.02, outerHalf), color: color, parent: root)
            x += step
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
