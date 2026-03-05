import SwiftUI
import UIKit
import Combine

struct MultiplayerConnectingView: View {
    let config: GameConfig
    @EnvironmentObject var navigator: AppNavigator
    @StateObject private var connector: MultiplayerConnector

    init(config: GameConfig) {
        self.config = config
        _connector = StateObject(wrappedValue: MultiplayerConnector(config: config))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if config.multiplayerMode == .online {
                onlineContent
            } else {
                localContent
            }
        }
        .onAppear { connector.start() }
        .onDisappear { connector.cancel() }
        .onChange(of: connector.isConnected) { _, connected in
            if connected {
                navigator.activeNetworkLayer = connector.networkLayer
                // Use the config received from host if available (joiner case)
                let activeConfig = connector.receivedConfig ?? config
                navigator.startGame(config: activeConfig)
            }
        }
    }

    // MARK: - Local play UI (unchanged behaviour)

    private var localContent: some View {
        VStack(spacing: 32) {
            Text("LOCAL PLAY")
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

    // MARK: - Online play UI (role picker → host/join flows)

    @ViewBuilder
    private var onlineContent: some View {
        switch connector.onlineState {
        case .choosingRole:
            choosingRoleView

        case .hosting(let code):
            hostingView(code: code)

        case .enteringCode(let draft):
            enteringCodeView(draft: draft)

        case .joining:
            joiningView
        }
    }

    private var choosingRoleView: some View {
        VStack(spacing: 32) {
            Text("ONLINE PLAY")
                .font(.system(size: 22, weight: .black, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 10)

            VStack(spacing: 16) {
                FuturisticButton(title: "HOST GAME", color: .cyan, width: 220) {
                    connector.hostOnline()
                }
                FuturisticButton(title: "JOIN GAME", color: .pink, width: 220) {
                    connector.beginJoinFlow()
                }
            }

            FuturisticButton(title: "BACK", color: .cyan.opacity(0.5), width: 140) {
                connector.cancel()
                navigator.goBack()
            }
        }
        .padding(40)
    }

    private func hostingView(code: String) -> some View {
        let spaced = code.map(String.init).joined(separator: "  ")
        return VStack(spacing: 28) {
            Text("ONLINE PLAY")
                .font(.system(size: 22, weight: .black, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 10)

            VStack(spacing: 8) {
                Text("ROOM CODE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.6))

                Text(spaced)
                    .font(.system(size: 36, weight: .black, design: .monospaced))
                    .foregroundColor(.cyan)
                    .neonGlow(color: .cyan, radius: 12)
                    .tracking(4)
            }
            .padding(.vertical, 20)
            .padding(.horizontal, 32)
            .background(Color.cyan.opacity(0.07))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.cyan.opacity(0.3), lineWidth: 1))

            ProgressView()
                .progressViewStyle(.circular)
                .tint(.cyan)
                .scaleEffect(1.5)

            Text("Waiting for opponent...")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.6))

            FuturisticButton(title: "CANCEL", color: .cyan.opacity(0.5), width: 140) {
                connector.cancel()
                navigator.goBack()
            }
        }
        .padding(40)
    }

    private func enteringCodeView(draft: String) -> some View {
        VStack(spacing: 28) {
            Text("ONLINE PLAY")
                .font(.system(size: 22, weight: .black, design: .monospaced))
                .foregroundColor(.pink)
                .neonGlow(color: .pink, radius: 10)

            VStack(spacing: 8) {
                Text("ENTER ROOM CODE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.pink.opacity(0.6))

                TextField("", text: Binding(
                    get: { draft },
                    set: { connector.updateDraft($0) }
                ))
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundColor(.pink)
                .multilineTextAlignment(.center)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.characters)
                .frame(maxWidth: 240)
                .padding(.vertical, 14)
                .background(Color.pink.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.pink.opacity(0.4), lineWidth: 1))
            }

            FuturisticButton(
                title: "JOIN",
                color: draft.count == 6 ? .pink : .pink.opacity(0.3),
                width: 200
            ) {
                guard draft.count == 6 else { return }
                connector.joinOnline(code: draft)
            }

            FuturisticButton(title: "BACK", color: .cyan.opacity(0.5), width: 140) {
                connector.cancel()
                navigator.goBack()
            }
        }
        .padding(40)
    }

    private var joiningView: some View {
        VStack(spacing: 28) {
            Text("CONNECTING...")
                .font(.system(size: 22, weight: .black, design: .monospaced))
                .foregroundColor(.pink)
                .neonGlow(color: .pink, radius: 10)

            ProgressView()
                .progressViewStyle(.circular)
                .tint(.pink)
                .scaleEffect(2)

            FuturisticButton(title: "CANCEL", color: .pink.opacity(0.5), width: 140) {
                connector.cancel()
                navigator.goBack()
            }
        }
        .padding(40)
    }
}

// MARK: - MultiplayerConnector

final class MultiplayerConnector: ObservableObject {

    enum OnlineState: Equatable {
        case choosingRole
        case hosting(code: String)
        case enteringCode(draft: String)
        case joining
    }

    let config: GameConfig

    @Published private(set) var statusText: String = "Searching..."
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var onlineState: OnlineState = .choosingRole

    private(set) var networkLayer: (any NetworkingLayer)?
    /// Config received from the host (joiner only) — overrides local selection
    private(set) var receivedConfig: GameConfig?

    private var mcLayer: MCNetworkingLayer?
    private var gkLayer: GKNetworkingLayer?

    init(config: GameConfig) { self.config = config }

    func start() {
        switch config.multiplayerMode {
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
            // Transition to role picker — actual matchmaking starts on HOST/JOIN tap
            onlineState = .choosingRole
            let gk = GKNetworkingLayer()
            gkLayer = gk
            networkLayer = gk
            gk.onReadyToStart = { [weak self] matchLength, difficulty in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.receivedConfig = GameConfig(
                        matchLength: matchLength,
                        difficulty: difficulty,
                        multiplayerMode: .online
                    )
                    self.isConnected = true
                }
            }
            gk.onPeerDisconnected = { [weak self] in
                DispatchQueue.main.async { self?.statusText = "Opponent disconnected." }
            }

        case .none:
            break
        }
    }

    // MARK: - Online actions

    func hostOnline() {
        guard let gk = gkLayer else { return }
        // Generate a 6-char alphanumeric code from UUID
        let raw = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let code = String(raw.filter { $0.isLetter || $0.isNumber }.prefix(6).uppercased())
        onlineState = .hosting(code: code)
        gk.startAsHost(roomCode: code, config: config)
    }

    func beginJoinFlow() {
        onlineState = .enteringCode(draft: "")
    }

    func updateDraft(_ raw: String) {
        let filtered = String(raw.filter { $0.isLetter || $0.isNumber }.prefix(6).uppercased())
        onlineState = .enteringCode(draft: filtered)
    }

    func joinOnline(code: String) {
        guard let gk = gkLayer else { return }
        onlineState = .joining
        gk.startAsJoiner(roomCode: code)
    }

    func cancel() {
        mcLayer?.disconnect()
        gkLayer?.cancelMatchmaking()
        networkLayer = nil
        mcLayer = nil
        gkLayer = nil
        isConnected = false
    }
}
