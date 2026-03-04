import Foundation

enum MapFactory {
    static func make(mapType: MapType) -> any MapProtocol {
        switch mapType {
        case .baseArena:     return MapA_BaseArena()
        case .circularArena: return MapB_CircularArena()
        case .advancedArena: return MapC_AdvancedArena()
        }
    }
}
