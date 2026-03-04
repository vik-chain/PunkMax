import Foundation

enum SoundEffect: String, CaseIterable {
    case explosion   = "explosion"
    case turn        = "turn"
    case ambientHum  = "ambientHum"
    case countdown   = "countdown"

    var fileName: String { rawValue }
    var fileExtension: String { "wav" }
    var loops: Bool { self == .ambientHum }
    var volume: Float {
        switch self {
        case .explosion:  return 0.8
        case .turn:       return 0.4
        case .ambientHum: return 0.15
        case .countdown:  return 0.7
        }
    }
}
