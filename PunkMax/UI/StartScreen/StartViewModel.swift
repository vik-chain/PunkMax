import Foundation

@Observable
final class StartViewModel {
    var showGrid: Bool = true
    var pulsePhase: Double = 0

    func onAppear() {
        pulsePhase = 0
    }
}
