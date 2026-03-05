import SceneKit
import UIKit
import simd

/// Map D — Grid Lock
/// Four 26×26 corner chambers connected to a 22×22 central courtyard via 10-wide corridors.
final class MapD_GridLock: MapProtocol {
    let mapType: MapType = .gridLock

    // Each player spawns in one corner chamber, facing inward
    let spawnPoints: [SIMD3<Float>] = [
        SIMD3<Float>(-36, 0, -36),  // NW
        SIMD3<Float>( 36, 0, -36),  // NE
        SIMD3<Float>( 36, 0,  36),  // SE
        SIMD3<Float>(-36, 0,  36),  // SW
    ]
    let spawnHeadings: [Float] = [
        Float.pi / 2,    // NW → face East
        0,               // NE → face South (+Z)
        -Float.pi / 2,   // SE → face West
        Float.pi,        // SW → face North (-Z)
    ]

    // MARK: - MapProtocol

    func isInBounds(_ position: SIMD3<Float>) -> Bool {
        let m = Constants.playerRadius + 0.1
        let x = position.x, z = position.z
        // Center courtyard (22×22, half = 11)
        if abs(x) < 11 - m && abs(z) < 11 - m { return true }
        // N/S corridors: x ∈ [-5,5], z ∈ [-36,36]
        if abs(x) < 5 - m && abs(z) < 36 - m { return true }
        // E/W corridors: z ∈ [-5,5], x ∈ [-36,36]
        if abs(z) < 5 - m && abs(x) < 36 - m { return true }
        // 4 corner chambers (26×26, half = 13) centered at ±36
        for (cx, cz): (Float, Float) in [(-36, -36), (36, -36), (-36, 36), (36, 36)] {
            if abs(x - cx) < 13 - m && abs(z - cz) < 13 - m { return true }
        }
        return false
    }

    func buildScene(into rootNode: SCNNode) {
        buildFloor(into: rootNode)
        buildCenterCourtyard(into: rootNode)
        buildCorridors(into: rootNode)
        buildCornerChambers(into: rootNode)
        buildDecorativePillars(into: rootNode)
    }

    // MARK: - Floor

    private func buildFloor(into root: SCNNode) {
        let floorGeo = SCNFloor()
        floorGeo.reflectivity = 0.04
        floorGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.04, green: 0.0, blue: 0.08, alpha: 1)
        root.addChildNode(SCNNode(geometry: floorGeo))
    }

    // MARK: - Center courtyard

    private func buildCenterCourtyard(into root: SCNNode) {
        // Raised platform tile
        let geo = SCNBox(width: 22, height: 0.3, length: 22, chamferRadius: 0.1)
        applyPlatformMaterial(to: geo, emission: UIColor(red: 0.5, green: 0.0, blue: 0.8, alpha: 0.3))
        let node = SCNNode(geometry: geo)
        node.position = SCNVector3(0, 0.15, 0)
        root.addChildNode(node)

        // Grid lines on courtyard floor
        addGridLines(to: root, at: SCNVector3Zero, size: 22, divisions: 4,
                     color: UIColor(red: 0.5, green: 0.0, blue: 0.8, alpha: 0.3))
    }

    // MARK: - Corridors

    private func buildCorridors(into root: SCNNode) {
        // N/S corridors: x-narrow, z-long
        // N corridor: x ∈ [-5,5], z ∈ [-36,-11]  center: z = -23.5
        // S corridor: x ∈ [-5,5], z ∈ [11,36]    center: z = 23.5
        let corridorConfigs: [(Float, Float, Float, Float)] = [
            // (cx, cz, width, length)
            (0,  -23.5, 10, 25),  // N corridor
            (0,   23.5, 10, 25),  // S corridor
            (-23.5, 0, 25, 10),   // W corridor
            ( 23.5, 0, 25, 10),   // E corridor
        ]

        for (cx, cz, w, l) in corridorConfigs {
            let geo = SCNBox(width: CGFloat(w), height: 0.2, length: CGFloat(l), chamferRadius: 0)
            applyPlatformMaterial(to: geo, emission: UIColor(red: 0.3, green: 0.0, blue: 0.6, alpha: 0.2))
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(cx, 0.1, cz)
            root.addChildNode(node)

            // Corridor side walls (along length)
            buildCorridorWalls(cx: cx, cz: cz, width: w, length: l, into: root)
        }
    }

    private func buildCorridorWalls(cx: Float, cz: Float, width: Float, length: Float, into root: SCNNode) {
        let isNS = length > width  // N/S corridor: length along Z
        let wallLen = length
        let wallOffsetAxis: Float = width / 2

        for sign: Float in [-1, 1] {
            let wallGeo = SCNBox(
                width: isNS ? CGFloat(Constants.wallThickness) : CGFloat(wallLen),
                height: CGFloat(Constants.wallHeight),
                length: isNS ? CGFloat(wallLen) : CGFloat(Constants.wallThickness),
                chamferRadius: 0
            )
            applyWallMaterial(to: wallGeo, color: UIColor(red: 0.5, green: 0.0, blue: 0.8, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            let wx = isNS ? cx + sign * wallOffsetAxis : cx
            let wz = isNS ? cz : cz + sign * wallOffsetAxis
            wallNode.position = SCNVector3(wx, Constants.wallHeight / 2, wz)
            root.addChildNode(wallNode)
        }
    }

    // MARK: - Corner chambers

    private func buildCornerChambers(into root: SCNNode) {
        let corners: [(Float, Float)] = [(-36, -36), (36, -36), (-36, 36), (36, 36)]
        for (cx, cz) in corners {
            // Floor tile
            let tileGeo = SCNBox(width: 26, height: 0.2, length: 26, chamferRadius: 0.1)
            applyPlatformMaterial(to: tileGeo, emission: UIColor(red: 1.0, green: 0.1, blue: 0.6, alpha: 0.15))
            let tileNode = SCNNode(geometry: tileGeo)
            tileNode.position = SCNVector3(cx, 0.1, cz)
            root.addChildNode(tileNode)

            addGridLines(to: root, at: SCNVector3(cx, 0.01, cz), size: 26, divisions: 4,
                         color: UIColor(red: 1.0, green: 0.1, blue: 0.6, alpha: 0.2))

            // 4 outer boundary walls
            buildChamberWalls(cx: cx, cz: cz, into: root)
        }
    }

    private func buildChamberWalls(cx: Float, cz: Float, into root: SCNNode) {
        // Half = 13; walls at ±13 from center
        // Only build outer walls (away from corridors / center)
        // We build all 4 walls; the corridor openings are logical gaps in isInBounds, not actual wall gaps
        // For visual clarity build full walls — corridors are narrow and players navigate through them
        let half: Float = 13
        let wallLen: Float = 26
        let configs: [(Float, Float, Bool)] = [
            // (offsetX, offsetZ, isAlongX)
            (0,     -half,  true),   // North wall
            (0,      half,  true),   // South wall
            (-half,  0,     false),  // West wall
            ( half,  0,     false),  // East wall
        ]
        for (ox, oz, alongX) in configs {
            let wallGeo = SCNBox(
                width: alongX ? CGFloat(wallLen) : CGFloat(Constants.wallThickness),
                height: CGFloat(Constants.wallHeight),
                length: alongX ? CGFloat(Constants.wallThickness) : CGFloat(wallLen),
                chamferRadius: 0
            )
            applyWallMaterial(to: wallGeo, color: UIColor(red: 1.0, green: 0.1, blue: 0.6, alpha: 1.0))
            let wallNode = SCNNode(geometry: wallGeo)
            wallNode.position = SCNVector3(cx + ox, Constants.wallHeight / 2, cz + oz)
            root.addChildNode(wallNode)
        }
    }

    // MARK: - Decorative pillars

    private func buildDecorativePillars(into root: SCNNode) {
        let corners: [(Float, Float)] = [(-36, -36), (36, -36), (-36, 36), (36, 36)]
        let pillarOffsets: [(Float, Float)] = [(-5, -5), (5, -5), (-5, 5), (5, 5)]
        for (cx, cz) in corners {
            for (ox, oz) in pillarOffsets {
                let geo = SCNBox(width: 3, height: 5, length: 3, chamferRadius: 0.2)
                let mat = SCNMaterial()
                mat.diffuse.contents = UIColor(red: 0.0, green: 0.1, blue: 0.15, alpha: 1)
                mat.emission.contents = UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 0.6)
                geo.firstMaterial = mat
                let node = SCNNode(geometry: geo)
                node.position = SCNVector3(cx + ox, 2.5, cz + oz)
                root.addChildNode(node)
            }
        }
    }

    // MARK: - Helpers

    private func addGridLines(to root: SCNNode, at center: SCNVector3, size: Float, divisions: Int, color: UIColor) {
        let half = size / 2
        let step = size / Float(divisions)
        for i in 0...divisions {
            let offset = -half + Float(i) * step
            addLine(from: SCNVector3(center.x + offset, center.y + 0.02, center.z - half),
                    to:   SCNVector3(center.x + offset, center.y + 0.02, center.z + half),
                    color: color, parent: root)
            addLine(from: SCNVector3(center.x - half, center.y + 0.02, center.z + offset),
                    to:   SCNVector3(center.x + half, center.y + 0.02, center.z + offset),
                    color: color, parent: root)
        }
    }

    private func addLine(from: SCNVector3, to: SCNVector3, color: UIColor, parent: SCNNode) {
        let source = SCNGeometrySource(vertices: [from, to])
        let element = SCNGeometryElement(indices: [Int32(0), Int32(1)], primitiveType: .line)
        let geo = SCNGeometry(sources: [source], elements: [element])
        geo.firstMaterial?.diffuse.contents = color
        parent.addChildNode(SCNNode(geometry: geo))
    }

    private func applyPlatformMaterial(to geometry: SCNGeometry, emission: UIColor) {
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.06, green: 0.03, blue: 0.10, alpha: 1)
        mat.emission.contents = emission
        geometry.firstMaterial = mat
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
