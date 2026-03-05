import Foundation

enum AIDifficulty: String, CaseIterable, Codable, Identifiable {
    case easy   = "Easy"
    case medium = "Medium"
    case hard   = "Hard"

    var id: String { rawValue }

    /// Budget for the flood-fill BFS (higher = evaluates more open space, slower)
    var floodBudget: Int {
        switch self {
        case .easy:   return 120
        case .medium: return 400
        case .hard:   return 1000
        }
    }

    /// Frames between turn re-evaluations (0 = every frame)
    var reactionDelay: Int {
        switch self {
        case .easy:   return 6
        case .medium: return 2
        case .hard:   return 0
        }
    }

    /// Probability of a random (non-optimal) turn per decision — gives Easy AI occasional mistakes
    var randomTurnChance: Double {
        switch self {
        case .easy:   return 0.03
        case .medium: return 0.00
        case .hard:   return 0.00
        }
    }

    /// Minimum line-of-sight clearance (units) before a direction is considered viable.
    /// Ensures the AI turns well before reaching an obstacle.
    var minSafeUnits: Float {
        switch self {
        case .easy:   return 6
        case .medium: return 16
        case .hard:   return 16   // satisfiable in 22-unit arms (Map C)
        }
    }

    /// Distance (units) at which the AI triggers a jump over a trail obstacle.
    /// nil = this difficulty never jumps.
    var jumpTriggerUnits: Float? {
        switch self {
        case .easy:   return nil    // Easy AI doesn't jump
        case .medium: return 6.0
        case .hard:   return 14.0
        }
    }

    /// Minimum clear-space ahead (units) before the AI activates boost.
    /// nil = this difficulty never boosts. High value prevents boosting into tight spaces.
    var minClearUnitsForBoost: Float? {
        switch self {
        case .easy:   return nil    // Easy AI never boosts
        case .medium: return 45.0
        case .hard:   return 28.0
        }
    }
}
