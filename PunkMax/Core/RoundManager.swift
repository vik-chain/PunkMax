import Foundation

enum RoundPhase {
    case countdown(TimeInterval)  // seconds remaining
    case playing
    case ended(RoundOutcome)
}

final class RoundManager {
    private(set) var currentRound: Int = 0
    private(set) var phase: RoundPhase = .countdown(Constants.betweenRoundDelay)
    private var countdownRemaining: TimeInterval = Constants.betweenRoundDelay

    var onCountdownTick: ((Int) -> Void)?      // fires each whole second
    var onRoundStart: (() -> Void)?
    var onRoundEnded: ((RoundOutcome) -> Void)?

    private var engine: GameEngine

    init(engine: GameEngine) {
        self.engine = engine
        engine.onRoundEnd = { [weak self] outcome in
            self?.handleRoundEnd(outcome)
        }
    }

    func startCountdown() {
        countdownRemaining = Constants.betweenRoundDelay
        phase = .countdown(countdownRemaining)
        onCountdownTick?(Int(ceil(countdownRemaining)))  // immediately show "3"
    }

    func tick(deltaTime dt: TimeInterval) {
        switch phase {
        case .countdown(let remaining):
            countdownRemaining -= dt
            if countdownRemaining <= 0 {
                beginRound()
            } else {
                let wholeSecondsNow = Int(ceil(countdownRemaining))
                let wholeSecondsBefore = Int(ceil(countdownRemaining + dt))
                if wholeSecondsNow != wholeSecondsBefore {
                    onCountdownTick?(wholeSecondsNow)
                }
                phase = .countdown(countdownRemaining)
            }
        case .playing:
            break   // engine handles its own round timer
        case .ended:
            break
        }
    }

    private func beginRound() {
        currentRound += 1
        phase = .playing
        engine.start()
        onRoundStart?()
    }

    private func handleRoundEnd(_ outcome: RoundOutcome) {
        phase = .ended(outcome)
        onRoundEnded?(outcome)
    }

    func reset() {
        currentRound = 0
        phase = .countdown(Constants.betweenRoundDelay)
        countdownRemaining = Constants.betweenRoundDelay
    }
}
