import Foundation
import simd

struct EliminationEvent {
    let playerID: PlayerID
    let position: SIMD3<Float>
}

final class GameEngine {
    private(set) var players: [any PlayerProtocol] = []
    private(set) var trailDatas: [PlayerID: TrailData] = [:]
    private(set) var grid = SpatialHashGrid()
    private(set) var map: any MapProtocol

    private(set) var isRunning: Bool = false
    private(set) var roundTime: TimeInterval = 0
    private(set) var graceElapsed: [PlayerID: TimeInterval] = [:]
    private var lastIntents: [PlayerID: TurnIntent] = [:]
    private var pendingTrailPoints: [PlayerID: [SIMD3<Float>]] = [:]

    var onElimination: ((EliminationEvent) -> Void)?
    var onRoundEnd: ((RoundOutcome) -> Void)?

    init(map: any MapProtocol) {
        self.map = map
    }

    func setupPlayers(_ players: [any PlayerProtocol]) {
        self.players = players
        self.trailDatas = [:]
        self.graceElapsed = [:]
        self.grid.clear()

        for player in players {
            trailDatas[player.id] = TrailData(playerID: player.id)
            graceElapsed[player.id] = 0
            pendingTrailPoints[player.id] = []
        }
    }

    func start() {
        isRunning = true
        roundTime = 0
    }

    func stop() {
        isRunning = false
    }

    func tick(deltaTime dt: TimeInterval) {
        guard isRunning else { return }
        roundTime += dt

        // Update grace periods
        for id in graceElapsed.keys {
            graceElapsed[id]! += dt
        }

        // Collect inputs and move players (no trail insertion yet)
        for player in players where player.state.isAlive {
            let intent = player.inputSource.turnIntent
            let prevIntent = lastIntents[player.id] ?? .none

            // Snap 90° turn on leading edge of intent (none → left/right)
            if intent != .none && prevIntent == .none {
                switch intent {
                case .left:  player.state.heading -= Constants.snapTurnAngle
                case .right: player.state.heading += Constants.snapTurnAngle
                case .none:  break
                }
                player.state.heading = normalizeAngle(player.state.heading)
            }
            lastIntents[player.id] = intent

            // Accelerate
            player.state.speed = min(player.state.speed + Constants.speedAcceleration * Float(dt), Constants.maxPlayerSpeed)

            // Advance position
            let forward = player.state.forwardVector
            player.state.position += forward * player.state.speed * Float(dt)

            // Clamp Y to surface
            let surfY = map.surfaceY(at: player.state.position)
            player.state.position.y = surfY

            player.state.survivalTime += dt
        }

        // Run AI decisions
        for player in players {
            guard player.state.isAlive, let ai = player as? AIPlayer else { continue }
            let intent = ai.controller.decide(state: ai.state, grid: grid, map: map)
            ai.aiHandler.set(intent)
        }

        // Collision detection — grid contains only OLD trail points, not current position
        let eliminated = CollisionSystem.check(
            players: players,
            grid: grid,
            map: map,
            gracePeriodElapsed: graceElapsed
        )

        for id in eliminated {
            if let player = players.first(where: { $0.id == id }), player.state.isAlive {
                player.state.isAlive = false
                let event = EliminationEvent(playerID: id, position: player.state.position)
                onElimination?(event)
            }
        }

        // Queue-based delayed grid insertion — last N points never in grid (prevents false self-collision)
        for player in players where player.state.isAlive {
            if let trail = trailDatas[player.id] {
                let added = trail.tryAppend(player.state.position)
                if added {
                    var pending = pendingTrailPoints[player.id] ?? []
                    pending.append(player.state.position)
                    if pending.count > Constants.safeTrailHeadCount {
                        let oldPoint = pending.removeFirst()
                        if graceElapsed[player.id, default: 0] > Constants.gracePeriodOther {
                            grid.insert(oldPoint, playerID: player.id)
                        }
                    }
                    pendingTrailPoints[player.id] = pending
                }
                player.state.trailLength = trail.approximateLength
            }
        }

        // Check round end condition
        evaluateRoundEnd()
    }

    func reset(newMap: (any MapProtocol)? = nil) {
        if let newMap = newMap {
            self.map = newMap
        }
        grid.clear()
        for trail in trailDatas.values { trail.reset() }
        isRunning = false
        roundTime = 0
        graceElapsed = [:]
        lastIntents = [:]
        pendingTrailPoints = [:]

        // Reset player states to spawn positions
        let spawnPoints = map.spawnPoints
        let spawnHeadings = map.spawnHeadings
        for (i, player) in players.enumerated() {
            let spawnIdx = i % spawnPoints.count
            player.state = PlayerState(position: spawnPoints[spawnIdx], heading: spawnHeadings[spawnIdx])
            graceElapsed[player.id] = 0
            if let ai = player as? AIPlayer {
                ai.controller.reset()
            }
            if let human = player as? HumanPlayer {
                human.touchHandler.reset()
            }
        }
    }

    var alivePlayers: [any PlayerProtocol] { players.filter { $0.state.isAlive } }

    private func evaluateRoundEnd() {
        let alive = alivePlayers

        if alive.isEmpty {
            onRoundEnd?(.tie)
            stop()
        } else if alive.count == 1 {
            onRoundEnd?(.winner(alive[0].id))
            stop()
        } else if roundTime >= Constants.roundDuration {
            // Timeout: surviving player with most trail wins; tie if equal
            if alive.count == 1 {
                onRoundEnd?(.winner(alive[0].id))
            } else {
                onRoundEnd?(.tie)
            }
            stop()
        }
    }

    private func normalizeAngle(_ angle: Float) -> Float {
        var a = angle
        while a >  Float.pi { a -= Float.pi * 2 }
        while a < -Float.pi { a += Float.pi * 2 }
        return a
    }
}
