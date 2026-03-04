import SceneKit
import UIKit

final class TrailRenderer {
    private var trailNodes: [PlayerID: SCNNode] = [:]
    private var lastPointCounts: [PlayerID: Int] = [:]
    private let parentNode: SCNNode

    init(parentNode: SCNNode) {
        self.parentNode = parentNode
    }

    func setup(players: [any PlayerProtocol]) {
        // Remove old nodes
        for node in trailNodes.values { node.removeFromParentNode() }
        trailNodes = [:]
        lastPointCounts = [:]

        for player in players {
            let node = SCNNode()
            parentNode.addChildNode(node)
            trailNodes[player.id] = node
            lastPointCounts[player.id] = 0
        }
    }

    func update(trailDatas: [PlayerID: TrailData], players: [any PlayerProtocol]) {
        for player in players {
            guard let trail = trailDatas[player.id],
                  let node = trailNodes[player.id] else { continue }

            let currentCount = trail.count
            let lastCount = lastPointCounts[player.id] ?? 0

            // Only rebuild geometry if new points were added
            guard currentCount != lastCount, currentCount >= 2 else { continue }

            if let geometry = TrailMeshBuilder.build(from: trail.points) {
                applyTrailMaterial(to: geometry, color: player.color)
                node.geometry = geometry
            }
            lastPointCounts[player.id] = currentCount
        }
    }

    func reset() {
        for node in trailNodes.values {
            node.geometry = nil
        }
        lastPointCounts = [:]
    }

    private func applyTrailMaterial(to geometry: SCNGeometry, color: UIColor) {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.emission.contents = color.withAlphaComponent(1.0)
        mat.lightingModel = .constant
        mat.isDoubleSided = true
        geometry.firstMaterial = mat
    }
}
