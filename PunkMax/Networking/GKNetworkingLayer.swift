import Foundation
import GameKit
import UIKit

/// Online multiplayer transport via GameKit / Game Center.
/// Uses room codes (djb2 % 9_999_999 → GKMatchRequest.playerGroup) so players with
/// the same code land in the same match without a UI matchmaker.
///
/// Caveats:
/// 1. Both players need active Game Center accounts.
/// 2. Works in TestFlight and production; NOT in Simulator or dev sandbox without entitlements.
/// 3. `GKMatchmaker.shared().cancel()` must be called if the user backs out.
/// 4. `match.players` is EMPTY at the findMatch callback — only populated after .connected delegate event.
final class GKNetworkingLayer: NSObject, NetworkingLayer {

    // MARK: - Public API

    private(set) var isHost: Bool = false

    /// Called when both players are connected and config is ready.
    var onReadyToStart: ((MatchLength, AIDifficulty) -> Void)?
    /// Called when the peer disconnects mid-game.
    var onPeerDisconnected: (() -> Void)?

    // MARK: - Private

    private var match: GKMatch?
    private var pendingConfig: GameConfig?       // host stores this until peer connects
    private var incomingQueue: [InputSnapshot] = []
    private let queueLock = NSLock()

    // MARK: - Room code → playerGroup

    /// djb2 hash of the room code string, clamped to 1…9_999_999.
    static func playerGroup(for code: String) -> Int {
        var hash: UInt32 = 5381
        for byte in code.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt32(byte)
        }
        return max(1, Int(hash % 9_999_999))
    }

    // MARK: - Authentication

    static func authenticateLocalPlayer(completion: @escaping (Bool) -> Void) {
        let local = GKLocalPlayer.local
        local.authenticateHandler = { _, error in
            completion(local.isAuthenticated && error == nil)
        }
    }

    // MARK: - Matchmaking

    /// Start matchmaking as host. The host sends config to the joiner upon connection.
    func startAsHost(roomCode: String, config: GameConfig) {
        pendingConfig = config
        findMatch(roomCode: roomCode)
    }

    /// Start matchmaking as joiner. Config is received from the host after connection.
    func startAsJoiner(roomCode: String) {
        pendingConfig = nil
        findMatch(roomCode: roomCode)
    }

    func cancelMatchmaking() {
        GKMatchmaker.shared().cancel()
        match?.disconnect()
        match = nil
    }

    // MARK: - NetworkingLayer

    func sendInputSnapshot(_ snapshot: InputSnapshot) {
        guard let match else { return }
        guard let data = try? JSONEncoder().encode(GKMessage.inputSnapshot(snapshot)) else { return }
        try? match.sendData(toAllPlayers: data, with: .unreliable)
    }

    func receiveSnapshots() -> [InputSnapshot] {
        queueLock.lock()
        defer { queueLock.unlock() }
        let batch = incomingQueue
        incomingQueue.removeAll()
        return batch
    }

    func connect(roomID: String) async throws {
        // Matchmaking is initiated by startAsHost / startAsJoiner; roomID unused here.
    }

    func disconnect() {
        cancelMatchmaking()
    }

    // MARK: - Internal

    private func findMatch(roomCode: String) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        request.playerGroup = GKNetworkingLayer.playerGroup(for: roomCode)

        GKMatchmaker.shared().findMatch(for: request) { [weak self] match, error in
            guard let self, let match, error == nil else { return }
            self.match = match
            match.delegate = self
        }
    }

    // MARK: - Host determination

    private func determineRole(match: GKMatch) {
        // Lowest lexicographic gamePlayerID = host
        var ids = match.players.map(\.gamePlayerID)
        ids.append(GKLocalPlayer.local.gamePlayerID)
        ids.sort()
        isHost = ids.first == GKLocalPlayer.local.gamePlayerID
    }
}

// MARK: - GKMessage envelope

private enum GKMessage: Codable {
    case configSync(matchLengthRaw: String, difficultyRaw: String)
    case inputSnapshot(InputSnapshot)
}

// MARK: - GKMatchDelegate

extension GKNetworkingLayer: GKMatchDelegate {

    func match(_ match: GKMatch, player: GKPlayer, didChange connectionState: GKPlayerConnectionState) {
        guard connectionState == .connected else {
            if connectionState == .disconnected {
                DispatchQueue.main.async { self.onPeerDisconnected?() }
            }
            return
        }

        // Determine host only after connection (match.players is populated here)
        determineRole(match: match)

        if isHost, let config = pendingConfig {
            // Host sends config and signals start immediately
            let msg = GKMessage.configSync(matchLengthRaw: config.matchLength.rawValue,
                                           difficultyRaw: config.difficulty.rawValue)
            if let data = try? JSONEncoder().encode(msg) {
                try? match.sendData(toAllPlayers: data, with: .reliable)
            }
            DispatchQueue.main.async {
                self.onReadyToStart?(config.matchLength, config.difficulty)
            }
        }
        // Joiner waits for configSync message (handled in didReceive)
    }

    func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard let msg = try? JSONDecoder().decode(GKMessage.self, from: data) else { return }
        switch msg {
        case .configSync(let matchLenRaw, let diffRaw):
            // Joiner receives host's match length + difficulty selection
            guard let matchLength = MatchLength(rawValue: matchLenRaw),
                  let difficulty  = AIDifficulty(rawValue: diffRaw) else { return }
            DispatchQueue.main.async {
                self.onReadyToStart?(matchLength, difficulty)
            }
        case .inputSnapshot(let snapshot):
            queueLock.lock()
            incomingQueue.append(snapshot)
            queueLock.unlock()
        }
    }
}
