import Foundation

@Observable
final class MapSelectionViewModel {
    var matchLength: MatchLength = .bestOf3
    var selectedDifficulty: AIDifficulty = .medium
    var multiplayerMode: MultiplayerMode = .none

    func buildConfig() -> GameConfig {
        GameConfig(matchLength: matchLength, difficulty: selectedDifficulty, multiplayerMode: multiplayerMode)
    }
}
