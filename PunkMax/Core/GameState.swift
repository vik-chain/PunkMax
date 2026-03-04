import Foundation

typealias PlayerID = UUID

enum AppScreen: Equatable {
    case start
    case mapSelect
    case connecting(GameConfig)
    case game(GameConfig)
    case summary(MatchStats)
}

enum MultiplayerMode: Equatable {
    case none
    case local   // MultipeerConnectivity
    case online  // GameKit
}

struct GameConfig: Equatable {
    let mapType: MapType
    let difficulty: AIDifficulty
    let multiplayerMode: MultiplayerMode
}

struct MatchStats: Equatable {
    let orderedPlayerIDs: [PlayerID]   // spawn order — use for table iteration
    let winCounts: [PlayerID: Int]
    let champion: PlayerID?
    let roundsPlayed: Int
    let totalDuration: TimeInterval
    let trailLengths: [PlayerID: Float]
    let avgSurvivalTimes: [PlayerID: TimeInterval]

    static let empty = MatchStats(
        orderedPlayerIDs: [],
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
