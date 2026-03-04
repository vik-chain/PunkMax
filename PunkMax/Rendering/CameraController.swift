import SceneKit
import simd

final class CameraController {
    let cameraNode: SCNNode

    private var smoothedHeading: Float = 0

    init(scene: SCNScene) {
        cameraNode = SCNNode()
        cameraNode.name = "camera"

        let cam = SCNCamera()
        cam.usesOrthographicProjection = false
        cam.fieldOfView = 80
        cam.zNear = 0.5
        cam.zFar = 500
        cameraNode.camera = cam

        scene.rootNode.addChildNode(cameraNode)
    }

    func update(trackedPosition: SIMD3<Float>, trackedHeading: Float, deltaTime: Float) {
        // Smooth heading to absorb snap turns
        smoothedHeading = lerpAngle(smoothedHeading, trackedHeading,
                                    t: Constants.cameraHeadingLerp * deltaTime * 60)

        let fwd = SIMD3<Float>(sin(smoothedHeading), 0, cos(smoothedHeading))

        // Desired camera position
        let desired = trackedPosition
            - fwd * Constants.cameraBehind
            + SIMD3<Float>(0, Constants.cameraHeight, 0)

        // Lerp position
        let alpha = min(Constants.cameraLerpXZ * deltaTime * 60, 1.0)
        cameraNode.simdPosition = mix(cameraNode.simdPosition, desired, t: alpha)

        // Point at look-ahead target
        let lookTarget = trackedPosition + fwd * Constants.cameraLookAhead
        pointAt(lookTarget)
    }

    func snapTo(position: SIMD3<Float>, heading: Float) {
        smoothedHeading = heading
        let fwd = SIMD3<Float>(sin(heading), 0, cos(heading))
        cameraNode.simdPosition = position
            - fwd * Constants.cameraBehind
            + SIMD3<Float>(0, Constants.cameraHeight, 0)
        pointAt(position + fwd * Constants.cameraLookAhead)
    }

    func freeze() {}

    // MARK: - Private

    private func pointAt(_ target: SIMD3<Float>) {
        let dir = target - cameraNode.simdPosition
        guard simd_length(dir) > 0.001 else { return }
        let d = simd_normalize(dir)
        let yaw   = atan2(-d.x, -d.z)
        let pitch = asin(max(-0.99, min(0.99, d.y)))
        cameraNode.eulerAngles = SCNVector3(pitch, yaw, 0)
    }

    private func lerpAngle(_ a: Float, _ b: Float, t: Float) -> Float {
        var diff = b - a
        while diff >  Float.pi { diff -= Float.pi * 2 }
        while diff < -Float.pi { diff += Float.pi * 2 }
        return a + diff * t
    }
}
