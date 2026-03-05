import SceneKit
import UIKit
import simd

/// Map C — Vortex Star Arena
/// 6-arm star layout radiating from a raised central hexagonal hub.
/// Each arm is slightly twisted (vortex effect). Void pits between arms are lethal.
final class MapC_AdvancedArena: MapProtocol {
    let mapType: MapType = .advancedArena

    // 4 spawn points at inner section of arms 0, 5, 1, 3 (~60% of arm length from hub)
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(  0,   0,  65),   // arm 0 (south)
        SIMD3<Float>(-56,   0,  32),   // arm 5 (south-west)
        SIMD3<Float>( 56,   0,  32),   // arm 1 (south-east)
        SIMD3<Float>(  0,   0, -65),   // arm 3 (north)
    ]
    let spawnHeadings: [Float] = [
        Float.pi,         // south → face north
        Float.pi / 2,     // south-west → face east
        -Float.pi / 2,    // south-east → face west
        0,                // north → face south
    ]

    // Hub geometry
    private let hubRadius: Float  = 22.0   // was 15
    private let hubHeight: Float  = 3.0

    // Arm geometry
    private let armLength: Float  = 70.0   // was 40
    private let armWidth: Float   = 22.0   // was 16
    private let armHeight: Float  = 1.5
    private let armCount: Int     = 6
    private let vortexTwistDeg: Float = 15.0

    // MARK: - MapProtocol

    func buildScene(into rootNode: SCNNode) {
        // Base floor (dark void)
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.04
        floorGeo.firstMaterial?.diffuse.contents = UIColor(white: 0.03, alpha: 1)
        rootNode.addChildNode(SCNNode(geometry: floorGeo))

        // Central hexagonal hub
        buildHub(into: rootNode)

        // 6 arms + side walls per arm
        for i in 0..<armCount {
            buildArm(index: i, into: rootNode)
            buildArmWalls(index: i, into: rootNode)
        }

        // Void pit panels between arms (visual recessed floor)
        for i in 0..<armCount {
            buildVoidPit(index: i, into: rootNode)
        }
    }

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let dist2D = sqrt(position.x * position.x + position.z * position.z)
        if dist2D < hubRadius + 2.0 { return true }
        for i in 0..<armCount {
            if isOnArm(i, position: position) { return true }
        }
        return false
    }

    func surfaceY(at position: SIMD3<Float>) -> Float {
        let dist2D = sqrt(position.x * position.x + position.z * position.z)
        if dist2D < hubRadius { return hubHeight }
        for i in 0..<armCount {
            if isOnArm(i, position: position) { return armHeight }
        }
        return 0.0
    }

    // MARK: - Hub

    private func buildHub(into root: SCNNode) {
        let tileW: Float = hubRadius * 1.0
        let tileD: Float = hubRadius * 0.58
        for i in 0..<6 {
            let angle = Float(i) * .pi / 3.0
            let geo = SCNBox(width: CGFloat(tileW), height: CGFloat(hubHeight),
                             length: CGFloat(tileD), chamferRadius: 0.05)
            applyPlatformMaterial(to: geo, emission: UIColor(red: 0.0, green: 0.5, blue: 1.0, alpha: 0.4))
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(0, hubHeight / 2, 0)
            node.eulerAngles.y = angle
            root.addChildNode(node)
        }
        let capGeo = SCNBox(width: CGFloat(hubRadius * 0.6), height: CGFloat(hubHeight),
                            length: CGFloat(hubRadius * 0.6), chamferRadius: 0.1)
        applyPlatformMaterial(to: capGeo, emission: UIColor(red: 0.0, green: 0.6, blue: 1.0, alpha: 0.5))
        let capNode = SCNNode(geometry: capGeo)
        capNode.position = SCNVector3(0, hubHeight / 2, 0)
        root.addChildNode(capNode)

        let ringGeo = SCNTorus(ringRadius: CGFloat(hubRadius - 0.5), pipeRadius: 0.3)
        let ringMat = SCNMaterial()
        ringMat.diffuse.contents = UIColor(red: 0.0, green: 0.7, blue: 1.0, alpha: 1.0)
        ringMat.emission.contents = UIColor(red: 0.0, green: 0.7, blue: 1.0, alpha: 1.0)
        ringGeo.firstMaterial = ringMat
        let ringNode = SCNNode(geometry: ringGeo)
        ringNode.position = SCNVector3(0, hubHeight + 0.3, 0)
        root.addChildNode(ringNode)
    }

    // MARK: - Arms

    private func armBaseAngle(_ index: Int) -> Float {
        return Float(index) * (.pi * 2.0 / Float(armCount))
    }

    private func armCenterPosition(_ index: Int) -> SIMD3<Float> {
        let baseAngle = armBaseAngle(index)
        let midAngle = baseAngle + vortexTwistDeg / 2.0 * .pi / 180.0
        let dist = hubRadius + armLength / 2.0
        return SIMD3<Float>(sin(midAngle) * dist, 0, cos(midAngle) * dist)
    }

    private func buildArm(index: Int, into root: SCNNode) {
        let baseAngle = armBaseAngle(index)
        let rotAngle = baseAngle + vortexTwistDeg / 2.0 * .pi / 180.0

        let geo = SCNBox(width: CGFloat(armWidth), height: CGFloat(armHeight),
                         length: CGFloat(armLength), chamferRadius: 0.05)
        applyPlatformMaterial(to: geo, emission: UIColor(red: 0.0, green: 0.35, blue: 0.8, alpha: 0.35))
        let node = SCNNode(geometry: geo)
        let center = armCenterPosition(index)
        node.position = SCNVector3(center.x, armHeight / 2, center.z)
        node.eulerAngles.y = rotAngle
        root.addChildNode(node)

        // Glowing center strip along arm length
        let edgeGeo = SCNBox(width: 0.2, height: 0.15, length: CGFloat(armLength), chamferRadius: 0)
        let edgeMat = SCNMaterial()
        edgeMat.diffuse.contents = UIColor(red: 0.0, green: 0.6, blue: 1.0, alpha: 1.0)
        edgeMat.emission.contents = UIColor(red: 0.0, green: 0.5, blue: 1.0, alpha: 1.0)
        edgeGeo.firstMaterial = edgeMat
        let edgeNode = SCNNode(geometry: edgeGeo)
        edgeNode.position = SCNVector3(center.x, armHeight + 0.1, center.z)
        edgeNode.eulerAngles.y = rotAngle
        root.addChildNode(edgeNode)
    }

    // MARK: - Arm kill walls

    private func buildArmWalls(index: Int, into root: SCNNode) {
        let baseAngle = armBaseAngle(index)
        let rotAngle = baseAngle + vortexTwistDeg / 2.0 * .pi / 180.0
        let center = armCenterPosition(index)
        let cosA = cos(rotAngle)
        let sinA = sin(rotAngle)

        // Two side walls along arm length edges (offset in SceneKit local X)
        let sideOffsets: [Float] = [-armWidth / 2, armWidth / 2]
        for offset in sideOffsets {
            // SceneKit local X in world: (cos(rotAngle), 0, -sin(rotAngle))
            let wx = center.x + offset * cosA
            let wz = center.z - offset * sinA

            let wallGeo = SCNBox(width: CGFloat(Constants.wallThickness),
                                 height: CGFloat(Constants.wallHeight),
                                 length: CGFloat(armLength), chamferRadius: 0)
            applyWallMaterial(to: wallGeo)
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(wx, Constants.wallHeight / 2, wz)
            wallNode.eulerAngles.y = rotAngle
            root.addChildNode(wallNode)
        }

        // End-cap wall at arm tip (SceneKit local Z direction: (sin(rotAngle), 0, cos(rotAngle)))
        let tipX = center.x + sinA * armLength / 2
        let tipZ = center.z + cosA * armLength / 2
        let capGeo = SCNBox(width: CGFloat(armWidth),
                            height: CGFloat(Constants.wallHeight),
                            length: CGFloat(Constants.wallThickness), chamferRadius: 0)
        applyWallMaterial(to: capGeo)
        let capNode = SCNNode(geometry: capGeo)
        capNode.position = SCNVector3(tipX, Constants.wallHeight / 2, tipZ)
        capNode.eulerAngles.y = rotAngle
        root.addChildNode(capNode)
    }

    // MARK: - Void pits

    private func buildVoidPit(index: Int, into root: SCNNode) {
        let angle0 = armBaseAngle(index)
        let angle1 = armBaseAngle((index + 1) % armCount)
        let midAngle = (angle0 + angle1) / 2.0
        let dist: Float = hubRadius + armLength * 0.45
        let px = sin(midAngle) * dist
        let pz = cos(midAngle) * dist

        let pitSize = armLength * 0.55
        let pitGeo = SCNBox(width: CGFloat(pitSize), height: 0.4,
                            length: CGFloat(pitSize * 0.7), chamferRadius: 0)
        let pitMat = SCNMaterial()
        pitMat.diffuse.contents = UIColor(red: 0.02, green: 0.0, blue: 0.04, alpha: 1.0)
        pitMat.emission.contents = UIColor(red: 0.1, green: 0.0, blue: 0.2, alpha: 0.3)
        pitGeo.firstMaterial = pitMat
        let pitNode = SCNNode(geometry: pitGeo)
        pitNode.position = SCNVector3(px, -0.3, pz)
        pitNode.eulerAngles.y = midAngle
        root.addChildNode(pitNode)
    }

    // MARK: - Arm membership test

    private func isOnArm(_ index: Int, position: SIMD3<Float>) -> Bool {
        let center = armCenterPosition(index)
        let rotAngle = armBaseAngle(index) + vortexTwistDeg / 2.0 * .pi / 180.0
        let dx = position.x - center.x
        let dz = position.z - center.z
        let cosA = cos(-rotAngle)
        let sinA = sin(-rotAngle)
        let localX = dx * cosA - dz * sinA
        let localZ = dx * sinA + dz * cosA
        return abs(localX) < armWidth / 2 - Constants.playerRadius && abs(localZ) < armLength / 2 + 1.0
    }

    // MARK: - Shared helpers

    private func applyWallMaterial(to geometry: SCNGeometry) {
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.0, green: 0.5, blue: 0.9, alpha: 0.4)
        mat.emission.contents = UIColor(red: 0.0, green: 0.3, blue: 0.8, alpha: 1.0)
        mat.transparency = 0.5
        mat.isDoubleSided = true
        geometry.firstMaterial = mat
    }

    private func applyPlatformMaterial(to geometry: SCNGeometry, emission: UIColor) {
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.06, green: 0.07, blue: 0.12, alpha: 1.0)
        mat.emission.contents = emission
        mat.metalness.contents = 0.7
        mat.roughness.contents = 0.3
        mat.lightingModel = .physicallyBased
        geometry.firstMaterial = mat
    }
}
