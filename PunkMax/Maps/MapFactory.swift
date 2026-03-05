import Foundation

enum MapFactory {
    static func make(mapType: MapType) -> any MapProtocol {
        switch mapType {
        case .baseArena:     return MapA_BaseArena()
        case .circularArena: return MapB_IrisArena()
        case .advancedArena: return MapC_AdvancedArena()
        case .gridLock:      return MapD_GridLock()
        case .bullseye:      return MapE_Bullseye()
        case .divide:        return MapF_Divide()
        }
    }
}
