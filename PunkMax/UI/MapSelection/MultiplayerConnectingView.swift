import SwiftUI
import UIKit
import Combine

struct MultiplayerConnectingView: View {
    let config: GameConfig
    @EnvironmentObject var navigator: AppNavigator
    @StateObject private var connector: MultiplayerConnector

    init(config: GameConfig) {
        self.config = config
        _connector = StateObject(wrappedValue: MultiplayerConnector(mode: config.multiplayerMode))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 32) {
                Text(config.multiplayerMode == .local ? "LOCAL PLAY" : "ONLINE PLAY")
                    .font(.system(size: 22, weight: .black, design: .monospaced))
                    .foregroundColor(.cyan)
                    .neonGlow(color: .cyan, radius: 10)

                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.cyan)
                    .scaleEffect(2)

                Text(connector.statusText)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.7))
                    .multilineTextAlignment(.center)

                FuturisticButton(title: "CANCEL", color: .cyan.opacity(0.6), width: 140) {
                    connector.cancel()
                    navigator.goBack()
                }
            }
            .padding(40)
        }
        .onAppear { connector.start() }
        .onDisappear { connector.cancel() }
        .onChange(of: connector.isConnected) { _, connected in
            if connected {
                navigator.activeNetworkLayer = connector.networkLayer
                navigator.startGame(config: config)
            }
        }
    }
}

// MARK: - MultiplayerConnector

final class MultiplayerConnector: ObservableObject {
    let mode: MultiplayerMode
    @Published private(set) var statusText: String = "Searching..."
    @Published private(set) var isConnected: Bool = false
    private(set) var networkLayer: (any NetworkingLayer)?

    private var mcLayer: MCNetworkingLayer?

    init(mode: MultiplayerMode) { self.mode = mode }

    func start() {
        switch mode {
        case .local:
            statusText = "Searching for nearby players...\n(\(UIDevice.current.name))"
            let mc = MCNetworkingLayer()
            mcLayer = mc
            networkLayer = mc
            mc.onPeerConnected = { [weak self] in
                DispatchQueue.main.async {
                    self?.statusText = "Player found! Starting..."
                    self?.isConnected = true
                }
            }
            mc.startAdvertising()
            mc.startBrowsing()
        case .online:
            statusText = "Online play requires Game Center.\nNot yet supported on this device."
            // GKMatchmakerViewController requires UIKit presentation — not wired here yet.
            // Set up GKNetworkingLayer for future integration.
            let gk = GKNetworkingLayer()
            networkLayer = gk
            gk.onMatchFound = { [weak self] in
                DispatchQueue.main.async {
                    self?.statusText = "Match found! Starting..."
                    self?.isConnected = true
                }
            }
        case .none:
            break
        }
    }

    func cancel() {
        mcLayer?.disconnect()
        networkLayer?.disconnect()
        networkLayer = nil
        mcLayer = nil
        isConnected = false
    }
}
