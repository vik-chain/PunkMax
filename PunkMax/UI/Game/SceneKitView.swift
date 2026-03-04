import SwiftUI
import SceneKit

struct SceneKitView: UIViewRepresentable {
    let coordinator: GameSceneCoordinator

    func makeCoordinator() -> Coordinator {
        Coordinator(gameCoordinator: coordinator)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = coordinator.scene
        view.pointOfView = coordinator.cameraController.cameraNode
        view.delegate = context.coordinator
        view.isPlaying = true
        view.rendersContinuously = true
        view.antialiasingMode = .multisampling2X
        view.showsStatistics = false
        view.backgroundColor = .black

        // Touch overlay is handled by parent GameView's ZStack
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if uiView.scene !== coordinator.scene {
            uiView.scene = coordinator.scene
        }
        uiView.pointOfView = coordinator.cameraController.cameraNode
    }

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        let gameCoordinator: GameSceneCoordinator

        init(gameCoordinator: GameSceneCoordinator) {
            self.gameCoordinator = gameCoordinator
        }

        nonisolated func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            let dt = gameCoordinator.lastUpdateTime == 0 ? 0.016 : min(time - gameCoordinator.lastUpdateTime, 0.05)
            gameCoordinator.lastUpdateTime = time
            gameCoordinator.update(deltaTime: dt)
        }
    }
}
