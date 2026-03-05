import Foundation
import MultipeerConnectivity
import UIKit

/// Local multiplayer transport via MultipeerConnectivity (LAN/Bluetooth, no auth required).
/// One device advertises; others browse and connect. Uses input-lockstep: only InputSnapshot is sent.
final class MCNetworkingLayer: NSObject, NetworkingLayer {

    private let serviceType = "punkmax-game"
    private let localPeerID = MCPeerID(displayName: UIDevice.current.name)
    private var session: MCSession!
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    private var incomingQueue: [InputSnapshot] = []
    private let queueLock = NSLock()

    /// Advertiser is always the host in LAN mode
    var isHost: Bool = true

    var onPeerConnected: (() -> Void)?
    var onPeerDisconnected: (() -> Void)?

    override init() {
        super.init()
        session = MCSession(peer: localPeerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
    }

    /// Start advertising (host role)
    func startAdvertising() {
        advertiser = MCNearbyServiceAdvertiser(peer: localPeerID, discoveryInfo: nil, serviceType: serviceType)
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()
    }

    /// Start browsing (guest role)
    func startBrowsing() {
        browser = MCNearbyServiceBrowser(peer: localPeerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
    }

    func stopDiscovery() {
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        advertiser = nil
        browser = nil
    }

    // MARK: - NetworkingLayer

    func sendInputSnapshot(_ snapshot: InputSnapshot) {
        guard !session.connectedPeers.isEmpty,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }

    func receiveSnapshots() -> [InputSnapshot] {
        queueLock.lock()
        defer { queueLock.unlock() }
        let batch = incomingQueue
        incomingQueue.removeAll()
        return batch
    }

    func connect(roomID: String) async throws {
        // For MC, connection is peer-initiated via browse/advertise; roomID unused.
        startBrowsing()
    }

    func disconnect() {
        stopDiscovery()
        session.disconnect()
    }
}

// MARK: - MCSessionDelegate

extension MCNetworkingLayer: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .connected:    self.onPeerConnected?()
            case .notConnected: self.onPeerDisconnected?()
            default: break
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let snapshot = try? JSONDecoder().decode(InputSnapshot.self, from: data) else { return }
        queueLock.lock()
        incomingQueue.append(snapshot)
        queueLock.unlock()
    }

    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MCNetworkingLayer: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept first incoming connection
        invitationHandler(true, session)
    }
}

// MARK: - MCNearbyServiceBrowserDelegate

extension MCNetworkingLayer: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        // Auto-invite the first peer found
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 30)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}
}
