import Foundation
import GameKit
import UIKit

/// Online multiplayer transport via GameKit / Game Center.
/// Requires Game Center authentication. Uses GKMatch for real-time data.
/// Input-lockstep: only InputSnapshot (~10 bytes/frame) is transmitted.
final class GKNetworkingLayer: NSObject, NetworkingLayer {

    private var match: GKMatch?
    private var incomingQueue: [InputSnapshot] = []
    private let queueLock = NSLock()

    var onMatchFound: (() -> Void)?
    var onPeerDisconnected: (() -> Void)?

    // MARK: - Authentication

    static func authenticateLocalPlayer(presentingViewController: UIViewController? = nil, completion: @escaping (Bool) -> Void) {
        let localPlayer = GKLocalPlayer.local
        localPlayer.authenticateHandler = { viewController, error in
            if let vc = viewController, let presenter = presentingViewController {
                presenter.present(vc, animated: true)
            } else if localPlayer.isAuthenticated {
                completion(true)
            } else {
                completion(false)
            }
        }
    }

    // MARK: - Matchmaking

    func findMatch(from viewController: UIViewController, completion: @escaping (Error?) -> Void) {
        guard GKLocalPlayer.local.isAuthenticated else {
            completion(NSError(domain: "GKNetworkingLayer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Not authenticated with Game Center"]))
            return
        }
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        let vc = GKMatchmakerViewController(matchRequest: request)
        vc?.matchmakerDelegate = self
        if let vc {
            viewController.present(vc, animated: true)
        }
    }

    // MARK: - NetworkingLayer

    func sendInputSnapshot(_ snapshot: InputSnapshot) {
        guard let match, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? match.sendData(toAllPlayers: data, with: .reliable)
    }

    func receiveSnapshots() -> [InputSnapshot] {
        queueLock.lock()
        defer { queueLock.unlock() }
        let batch = incomingQueue
        incomingQueue.removeAll()
        return batch
    }

    func connect(roomID: String) async throws {
        // GameKit uses matchmaker UI; roomID unused in this transport.
    }

    func disconnect() {
        match?.disconnect()
        match = nil
    }
}

// MARK: - GKMatchDelegate

extension GKNetworkingLayer: GKMatchDelegate {
    func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard let snapshot = try? JSONDecoder().decode(InputSnapshot.self, from: data) else { return }
        queueLock.lock()
        incomingQueue.append(snapshot)
        queueLock.unlock()
    }

    func match(_ match: GKMatch, player: GKPlayer, didChange connectionState: GKPlayerConnectionState) {
        if connectionState == .disconnected {
            DispatchQueue.main.async { self.onPeerDisconnected?() }
        }
    }
}

// MARK: - GKMatchmakerViewControllerDelegate

extension GKNetworkingLayer: GKMatchmakerViewControllerDelegate {
    func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        viewController.dismiss(animated: true)
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: Error) {
        viewController.dismiss(animated: true)
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        viewController.dismiss(animated: true)
        self.match = match
        match.delegate = self
        DispatchQueue.main.async { self.onMatchFound?() }
    }
}
