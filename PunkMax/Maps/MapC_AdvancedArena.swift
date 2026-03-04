import SceneKit
import UIKit
import simd

final class MapC_AdvancedArena: MapProtocol {
    let mapType: MapType = .advancedArena
    let spawnPoints: [SIMD3<Float>] = Constants.spawnPoints
    let spawnHeadings: [Float] = Constants.spawnHeadings

    // Platform definitions: (center X, center Z, width, depth, elevationY)
    private let platforms: [(Float, Float, Float, Float, Float)] = [
        ( 0,   0,   16, 16, 2.0),   // Center platform
        (-18, -18,  10, 10, 1.5),   // Corner platforms
        ( 18,  18,  10, 10, 1.5),
    ]

    // Obstacle pillars: (x, z, size)
    private let pillars: [(Float, Float, Float)] = [
        (-10,  10, 2.5),
        ( 10, -10, 2.5),
        (-10, -10, 2.5),
        ( 10,  10, 2.5),
    ]

    func buildScene(into rootNode: SCNNode) {
        let half = Constants.arenaHalf
        let size = Constants.arenaSize

        // Base floor
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.05
        floorGeo.firstMaterial?.diffuse.contents = UIColor(white: 0.04, alpha: 1)
        rootNode.addChildNode(SCNNode(geometry: floorGeo))

        // Boundary walls (same as Map A)
        for (x, y, z, ey, w) in wallConfigs(half: half, size: size) {
            let wallGeo = SCNBox(width: CGFloat(w), height: CGFloat(Constants.wallHeight), length: CGFloat(Constants.wallThickness), chamferRadius: 0)
            applyWallMaterial(to: wallGeo)
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(x, y, z)
            wallNode.eulerAngles.y = ey
            rootNode.addChildNode(wallNode)
        }

        // Raised platforms
        for (px, pz, pw, pd, py) in platforms {
            let platformGeo = SCNBox(width: CGFloat(pw), height: CGFloat(py), length: CGFloat(pd), chamferRadius: 0.1)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1)
            mat.emission.contents = UIColor(red: 0.0, green: 0.3, blue: 0.6, alpha: 0.3)
            platformGeo.firstMaterial = mat
            let platformNode = SCNNode(geometry: platformGeo)
            platformNode.position = SCNVector3(px, py / 2, pz)
            rootNode.addChildNode(platformNode)

            // Ramps on each side
            addRamp(to: rootNode, platformX: px, platformZ: pz, platformY: py, platformW: pw, platformD: pd, side: 0)
            addRamp(to: rootNode, platformX: px, platformZ: pz, platformY: py, platformW: pw, platformD: pd, side: 1)
        }

        // Obstacle pillars
        for (px, pz, pSize) in pillars {
            let pillarGeo = SCNBox(width: CGFloat(pSize), height: 4.0, length: CGFloat(pSize), chamferRadius: 0.2)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.15, alpha: 1)
            mat.emission.contents = UIColor(red: 0.0, green: 0.2, blue: 0.5, alpha: 0.4)
            pillarGeo.firstMaterial = mat
            let pillarNode = SCNNode(geometry: pillarGeo)
            pillarNode.position = SCNVector3(px, 2.0, pz)
            rootNode.addChildNode(pillarNode)
        }
    }

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let margin: Float = Constants.playerRadius + 0.1
        let limit = Constants.arenaHalf - margin
        return abs(position.x) < limit && abs(position.z) < limit
    }

    func surfaceY(at position: SIMD3<Float>) -> Float {
        for (px, pz, pw, pd, py) in platforms {
            if abs(position.x - px) < pw / 2 && abs(position.z - pz) < pd / 2 {
                return py
            }
        }
        return 0.0
    }

    private func addRamp(to node: SCNNode, platformX: Float, platformZ: Float, platformY: Float, platformW: Float, platformD: Float, side: Int) {
        let rampLength: Float = platformY / tan(Float.pi / 6)  // 30° angle
        let rampGeo = SCNBox(width: 3.0, height: 0.1, length: CGFloat(rampLength), chamferRadius: 0)
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.06, green: 0.1, blue: 0.15, alpha: 1)
        rampGeo.firstMaterial = mat

        let rampNode = SCNNode(geometry: rampGeo)
        let angle = atan2(platformY, rampLength)
        if side == 0 {
            rampNode.position = SCNVector3(platformX, platformY / 2, platformZ + platformD / 2 + rampLength / 2)
            rampNode.eulerAngles = SCNVector3(-angle, 0, 0)
        } else {
            rampNode.position = SCNVector3(platformX + platformW / 2 + rampLength / 2, platformY / 2, platformZ)
            rampNode.eulerAngles = SCNVector3(0, 0, angle)
        }
        node.addChildNode(rampNode)
    }

    private func wallConfigs(half: Float, size: Float) -> [(Float, Float, Float, Float, Float)] {
        [(0, Constants.wallHeight/2,  half, 0,     size),
         (0, Constants.wallHeight/2, -half, 0,     size),
         ( half, Constants.wallHeight/2, 0, .pi/2, size),
         (-half, Constants.wallHeight/2, 0, .pi/2, size)]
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
