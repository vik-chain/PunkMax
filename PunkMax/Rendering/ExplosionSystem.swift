import SceneKit
import UIKit

final class ExplosionSystem {
    private let parentNode: SCNNode

    init(parentNode: SCNNode) {
        self.parentNode = parentNode
    }

    func burst(at position: SIMD3<Float>, color: UIColor) {
        let particleSystem = SCNParticleSystem()
        particleSystem.birthRate = 300
        particleSystem.particleLifeSpan = 0.8
        particleSystem.particleLifeSpanVariation = 0.3
        particleSystem.emissionDuration = 0.15
        particleSystem.particleSize = 0.12
        particleSystem.particleSizeVariation = 0.08
        particleSystem.spreadingAngle = 180
        particleSystem.particleVelocity = 8
        particleSystem.particleVelocityVariation = 4
        particleSystem.particleColor = color
        particleSystem.emitterShape = SCNSphere(radius: 0.2)
        particleSystem.loops = false
        particleSystem.isAffectedByGravity = true
        particleSystem.particleColorVariation = SCNVector4(0.1, 0.1, 0.1, 0)

        let emitterNode = SCNNode()
        emitterNode.position = SCNVector3(position.x, position.y + 0.5, position.z)
        emitterNode.addParticleSystem(particleSystem)
        parentNode.addChildNode(emitterNode)

        // Auto-remove after effect completes
        let wait = SCNAction.wait(duration: 2.0)
        let remove = SCNAction.removeFromParentNode()
        emitterNode.runAction(SCNAction.sequence([wait, remove]))
    }
}
