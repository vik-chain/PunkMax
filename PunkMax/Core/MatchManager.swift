import Foundation
import Combine

final class MatchManager: ObservableObject {
    private(set) var winCounts: [PlayerID: Int] = [:]
    private(set) var roundsPlayed: Int = 0
    private(set) var matchStartTime: Date = Date()
    private(set) var champion: PlayerID?

    let winsToWin: Int

    init(winsToWin: Int = Constants.winsToWin) {
        self.winsToWin = winsToWin
    }

    var isMatchOver: Bool { champion != nil }

    func recordRoundResult(_ outcome: RoundOutcome) {
        roundsPlayed += 1
        switch outcome {
        case .winner(let id):
            winCounts[id, default: 0] += 1
            if winCounts[id]! >= winsToWin {
                champion = id
            }
        case .tie, .inProgress:
            break
        }
    }

    func buildStats(players: [any PlayerProtocol]) -> MatchStats {
        let totalDuration = Date().timeIntervalSince(matchStartTime)
        // Ensure every player has an entry, even with 0 wins
        var fullWinCounts: [PlayerID: Int] = [:]
        for p in players { fullWinCounts[p.id] = winCounts[p.id, default: 0] }
        var trailLengths: [PlayerID: Float] = [:]
        var avgSurvivalTimes: [PlayerID: TimeInterval] = [:]
        for player in players {
            trailLengths[player.id] = player.state.trailLength
            avgSurvivalTimes[player.id] = player.state.survivalTime / max(1, Double(roundsPlayed))
        }
        return MatchStats(
            orderedPlayerIDs: players.map(\.id),
            winCounts: fullWinCounts,
            champion: champion,
            roundsPlayed: roundsPlayed,
            totalDuration: totalDuration,
            trailLengths: trailLengths,
            avgSurvivalTimes: avgSurvivalTimes
        )
    }

    func reset() {
        winCounts = [:]
        roundsPlayed = 0
        matchStartTime = Date()
        champion = nil
    }
}
