import Foundation

typealias PlayerID = UUID

enum MatchLength: String, CaseIterable, Codable, Identifiable {
    case single  = "Single Game"
    case bestOf3 = "Best of 3"
    case bestOf5 = "Best of 5"

    var id: String { rawValue }
    var winsToWin: Int {
        switch self {
        case .single:  return 1
        case .bestOf3: return 2
        case .bestOf5: return 3
        }
    }
    var description: String {
        switch self {
        case .single:  return "One round decides it all."
        case .bestOf3: return "First to 2 wins."
        case .bestOf5: return "First to 3 wins."
        }
    }
}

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
    let matchLength: MatchLength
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
