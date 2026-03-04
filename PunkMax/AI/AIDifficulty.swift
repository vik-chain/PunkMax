import Foundation

enum AIDifficulty: String, CaseIterable, Codable, Identifiable {
    case easy   = "Easy"
    case medium = "Medium"
    case hard   = "Hard"

    var id: String { rawValue }

    var lookaheadCells: Int {
        switch self {
        case .easy:   return 4
        case .medium: return 8
        case .hard:   return 14
        }
    }

    var reactionDelay: Int {
        switch self {
        case .easy:   return 3
        case .medium: return 1
        case .hard:   return 0
        }
    }

    var randomTurnChance: Double {
        switch self {
        case .easy:   return 0.30
        case .medium: return 0.10
        case .hard:   return 0.00
        }
    }
}
