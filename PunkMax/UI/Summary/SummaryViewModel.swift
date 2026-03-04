import Foundation

@Observable
final class SummaryViewModel {
    let stats: MatchStats
    private let players: [PlayerID]

    init(stats: MatchStats) {
        self.stats = stats
        self.players = Array(stats.winCounts.keys)
    }

    var formattedDuration: String {
        let m = Int(stats.totalDuration) / 60
        let s = Int(stats.totalDuration) % 60
        return String(format: "%d:%02d", m, s)
    }

    func wins(for id: PlayerID) -> Int {
        stats.winCounts[id] ?? 0
    }

    func trailLength(for id: PlayerID) -> String {
        let len = stats.trailLengths[id] ?? 0
        return String(format: "%.0f m", len)
    }

    func avgSurvival(for id: PlayerID) -> String {
        let t = stats.avgSurvivalTimes[id] ?? 0
        return String(format: "%.1f s", t)
    }
}
