import Foundation

typealias PlayerID = UUID

enum AppScreen: Equatable {
    case start
    case mapSelect
    case game(GameConfig)
    case summary(MatchStats)
}

struct GameConfig: Equatable {
    let mapType: MapType
    let difficulty: AIDifficulty
}

struct MatchStats: Equatable {
    let winCounts: [PlayerID: Int]
    let champion: PlayerID?
    let roundsPlayed: Int
    let totalDuration: TimeInterval
    let trailLengths: [PlayerID: Float]
    let avgSurvivalTimes: [PlayerID: TimeInterval]

    static let empty = MatchStats(
        winCounts: [:],
        champion: nil,
        roundsPlayed: 0,
        totalDuration: 0,
        trailLengths: [:],
        avgSurvivalTimes: [:]
    )
}

enum RoundOutcome {
    case winner(PlayerID)
    case tie
    case inProgress
}
