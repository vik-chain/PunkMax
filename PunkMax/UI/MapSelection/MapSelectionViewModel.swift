import Foundation

@Observable
final class MapSelectionViewModel {
    var selectedMap: MapType = .baseArena
    var selectedDifficulty: AIDifficulty = .medium

    func buildConfig() -> GameConfig {
        GameConfig(mapType: selectedMap, difficulty: selectedDifficulty)
    }
}
