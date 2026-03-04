import Foundation

@Observable
final class MapSelectionViewModel {
    var selectedMap: MapType = .baseArena
    var selectedDifficulty: AIDifficulty = .medium
    var multiplayerMode: MultiplayerMode = .none

    func buildConfig() -> GameConfig {
        GameConfig(mapType: selectedMap, difficulty: selectedDifficulty, multiplayerMode: multiplayerMode)
    }
}
