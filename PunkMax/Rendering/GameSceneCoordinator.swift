import SceneKit
import UIKit
import Combine

// Shuffled no-repeat deck for map rotation.
private struct MapDeck {
    private var remaining: [MapType] = []
    init() { refill() }
    mutating func refill() { remaining = MapType.allCases.shuffled() }
    mutating func drawNext() -> MapType {
        if remaining.isEmpty { refill() }
        return remaining.removeFirst()
    }
}

// GameSceneCoordinator bridges SceneKit's render thread and SwiftUI.
// Game state is accessed from the render thread (nonisolated(unsafe) opts out of MainActor).
// @Published properties for HUD are updated via DispatchQueue.main.async.
final class GameSceneCoordinator: NSObject, ObservableObject {

    // MARK: - Published HUD state (main thread)
    @Published var hudCountdown: Int = 0
    @Published var hudIsCountingDown: Bool = false
    @Published var hudAliveCount: Int = 4
    @Published var hudRoundTime: Double = 0
    @Published var hudScores: [Int] = [0, 0, 0, 0]  // wins per player, indexed by spawn order
    @Published var hudJumpCharge: Float = 1.0         // human player jump charge (0...1)
    @Published var hudBoostCharge: Float = 1.0        // human player boost charge (0...1)
    @Published var hudIsBoostActive: Bool = false
    @Published var hudCurrentMap: MapType? = nil
    @Published var hudWinsToWin: Int = 3
    @Published var hudShowMapPreview: Bool = false

    // MARK: - Game state (render thread — single-threaded game loop)
    nonisolated(unsafe) var scene: SCNScene = SCNScene()
    nonisolated(unsafe) var engine: GameEngine
    nonisolated(unsafe) var matchManager: MatchManager = MatchManager()
    nonisolated(unsafe) var roundManager: RoundManager!
    nonisolated(unsafe) private var arenaNode: SCNNode = SCNNode()
    nonisolated(unsafe) private var mapDeck = MapDeck()
    nonisolated(unsafe) private var activeNetworkLayer: (any NetworkingLayer)?
    nonisolated(unsafe) private var remotePlayer: RemotePlayer?

    nonisolated(unsafe) private var trailRenderer: TrailRenderer!
    nonisolated(unsafe) private var explosionSystem: ExplosionSystem!
    nonisolated(unsafe) var cameraController: CameraController!

    nonisolated(unsafe) private var players: [any PlayerProtocol] = []
    nonisolated(unsafe) private var playerNodes: [PlayerID: SCNNode] = [:]
    nonisolated(unsafe) private var humanPlayer: HumanPlayer?
    nonisolated(unsafe) private var humanEliminated: Bool = false
    nonisolated(unsafe) var lastUpdateTime: TimeInterval = 0

    var onMatchEnded: ((MatchStats) -> Void)?

    override init() {
        let defaultMap = MapA_BaseArena()
        self.engine = GameEngine(map: defaultMap)
        super.init()
        roundManager = RoundManager(engine: engine)
        setupScene()
        setupCallbacks()
    }

    // MARK: - Configure for a game session

    nonisolated func configure(with config: GameConfig, networkLayer: (any NetworkingLayer)? = nil) {
        mapDeck = MapDeck()
        let firstMap = MapFactory.make(mapType: mapDeck.drawNext())
        engine = GameEngine(map: firstMap)
        roundManager = RoundManager(engine: engine)
        matchManager = MatchManager(winsToWin: config.matchLength.winsToWin)
        lastUpdateTime = 0
        let firstMapType = firstMap.mapType
        let winsToWin = config.matchLength.winsToWin
        DispatchQueue.main.async {
            self.hudCurrentMap = firstMapType
            self.hudWinsToWin = winsToWin
        }

        // Use pre-connected layer from connecting screen if provided
        if let networkLayer {
            activeNetworkLayer = networkLayer
        }

        // Clear existing scene (keeps same SCNScene reference so SCNView stays valid)
        scene.rootNode.childNodes.forEach { $0.removeFromParentNode() }

        setupScene()
        setupCallbacks()
        buildMatch(config: config)
    }

    // MARK: - Scene setup

    nonisolated private func setupScene() {
        let lightsNode = SCNNode()
        lightsNode.name = "lights"

        let directional = SCNLight()
        directional.type = .directional
        directional.intensity = Constants.directionalLightIntensity
        directional.color = UIColor.white
        directional.castsShadow = true
        let directionalNode = SCNNode()
        directionalNode.light = directional
        directionalNode.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 4, 0)
        lightsNode.addChildNode(directionalNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = Constants.ambientLightIntensity
        ambient.color = UIColor(red: 0.05, green: 0.05, blue: 0.15, alpha: 1.0)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        lightsNode.addChildNode(ambientNode)

        scene.rootNode.addChildNode(lightsNode)

        let particlesNode = SCNNode()
        particlesNode.name = "particles"
        scene.rootNode.addChildNode(particlesNode)
        explosionSystem = ExplosionSystem(parentNode: particlesNode)

        trailRenderer = TrailRenderer(parentNode: SCNNode())

        if cameraController == nil {
            cameraController = CameraController(scene: scene)
        } else {
            // Camera node is removed with childNodes.forEach removeAll; re-add here without recreating the CameraController
            scene.rootNode.addChildNode(cameraController.cameraNode)
        }
        scene.background.contents = UIColor.black
    }

    nonisolated private func buildMatch(config: GameConfig) {
        let map = engine.map

        arenaNode = SCNNode()
        arenaNode.name = "arena"
        map.buildScene(into: arenaNode)
        scene.rootNode.addChildNode(arenaNode)

        let spawnPoints = map.spawnPoints
        let spawnHeadings = map.spawnHeadings

        var newPlayers: [any PlayerProtocol] = []

        let human = HumanPlayer(
            spawnPoint: spawnPoints[0],
            spawnHeading: spawnHeadings[0],
            color: Constants.playerColors[0]
        )
        humanPlayer = human
        newPlayers.append(human)

        if config.multiplayerMode != .none {
            // Slot 1: remote human player driven by network
            // Online mode: pure 1v1 — no AI bots; host = index 0, joiner = index 1
            let isOnline = config.multiplayerMode == .online
            let humanSlot  = isOnline && activeNetworkLayer?.isHost == false ? 1 : 0
            let remoteSlot = humanSlot == 0 ? 1 : 0

            // Rebuild human at correct slot if online joiner
            if humanSlot == 1 {
                let joinerHuman = HumanPlayer(
                    spawnPoint: spawnPoints[1 % spawnPoints.count],
                    spawnHeading: spawnHeadings[1 % spawnHeadings.count],
                    color: Constants.playerColors[1]
                )
                humanPlayer = joinerHuman
                newPlayers = [joinerHuman]
            }

            let remote = RemotePlayer(
                spawnPoint: spawnPoints[remoteSlot % spawnPoints.count],
                spawnHeading: spawnHeadings[remoteSlot % spawnHeadings.count],
                color: Constants.playerColors[remoteSlot % Constants.playerColors.count]
            )
            remotePlayer = remote

            if humanSlot == 0 {
                newPlayers.append(remote)
            } else {
                newPlayers.insert(remote, at: 0)
            }

            // Local mode: add AI bots for slots 2–3
            if !isOnline {
                for i in 2..<4 {
                    newPlayers.append(AIPlayer(
                        spawnPoint: spawnPoints[i % spawnPoints.count],
                        spawnHeading: spawnHeadings[i % spawnHeadings.count],
                        color: Constants.playerColors[i % Constants.playerColors.count],
                        difficulty: config.difficulty
                    ))
                }
            }

            // Wire transport — use pre-connected layer if already set by connecting screen
            if activeNetworkLayer == nil {
                switch config.multiplayerMode {
                case .local:  activeNetworkLayer = MCNetworkingLayer()
                case .online: activeNetworkLayer = GKNetworkingLayer()
                case .none:   break
                }
            }
        } else {
            remotePlayer = nil
            activeNetworkLayer = nil
            for i in 1..<4 {
                let ai = AIPlayer(
                    spawnPoint: spawnPoints[i % spawnPoints.count],
                    spawnHeading: spawnHeadings[i % spawnHeadings.count],
                    color: Constants.playerColors[i % Constants.playerColors.count],
                    difficulty: config.difficulty
                )
                newPlayers.append(ai)
            }
        }

        players = newPlayers
        engine.setupPlayers(players)
        humanEliminated = false

        playerNodes = [:]
        let playersNode = SCNNode()
        playersNode.name = "players"
        for player in players {
            let sphere = makeSphereNode(color: player.color)
            let pos = player.state.position
            sphere.position = SCNVector3(pos.x, pos.y + Constants.playerRadius, pos.z)
            playersNode.addChildNode(sphere)
            playerNodes[player.id] = sphere
        }
        scene.rootNode.addChildNode(playersNode)

        let trailsNode = SCNNode()
        trailsNode.name = "trails"
        scene.rootNode.addChildNode(trailsNode)
        trailRenderer = TrailRenderer(parentNode: trailsNode)
        trailRenderer.setup(players: players)

        cameraController.snapTo(position: human.state.position, heading: human.state.heading)
        DispatchQueue.main.async { self.hudShowMapPreview = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.mapPreviewDuration) { [weak self] in
            guard let self else { return }
            DispatchQueue.main.async { self.hudShowMapPreview = false }
            self.roundManager.startCountdown()
        }
    }

    // MARK: - Callback wiring

    nonisolated private func setupCallbacks() {
        roundManager.onCountdownTick = { [weak self] seconds in
            DispatchQueue.main.async {
                self?.hudCountdown = seconds
                self?.hudIsCountingDown = true
            }
            AudioManager.shared.play(.countdown)
        }
        roundManager.onRoundStart = { [weak self] in
            DispatchQueue.main.async { self?.hudIsCountingDown = false }
        }
        roundManager.onRoundEnded = { [weak self] outcome in
            guard let self else { return }
            self.matchManager.recordRoundResult(outcome)
            let scores = self.players.map { self.matchManager.winCounts[$0.id, default: 0] }
            if self.matchManager.isMatchOver {
                let stats = self.matchManager.buildStats(players: self.players)
                DispatchQueue.main.async {
                    self.hudScores = scores
                    self.onMatchEnded?(stats)
                }
            } else {
                let nextMap = MapFactory.make(mapType: self.mapDeck.drawNext())
                let nextMapType = nextMap.mapType
                DispatchQueue.main.async {
                    self.hudScores = scores
                    self.hudCurrentMap = nextMapType
                    self.hudShowMapPreview = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + Constants.mapPreviewDuration) { [weak self] in
                    guard let self else { return }
                    self.arenaNode.childNodes.forEach { $0.removeFromParentNode() }
                    nextMap.buildScene(into: self.arenaNode)
                    self.engine.reset(newMap: nextMap)
                    self.trailRenderer.reset()
                    self.humanEliminated = false
                    self.updatePlayerNodes()
                    DispatchQueue.main.async { self.hudShowMapPreview = false }
                    self.roundManager.startCountdown()
                }
            }
        }
        engine.onElimination = { [weak self] event in
            guard let self else { return }
            if let player = self.players.first(where: { $0.id == event.playerID }) {
                self.explosionSystem.burst(at: event.position, color: player.color)
                AudioManager.shared.play(.explosion)
                if player.isHuman { self.humanEliminated = true }
            }
            DispatchQueue.main.async { self.hudAliveCount = self.engine.alivePlayers.count }
        }
    }

    // MARK: - Game loop (called from render thread)

    nonisolated func update(deltaTime dt: TimeInterval) {
        // Drain network input → remote player
        if let net = activeNetworkLayer, let remote = remotePlayer {
            for snapshot in net.receiveSnapshots() where snapshot.playerID == remote.id {
                remote.applySnapshot(snapshot)
            }
        }
        // Send local input to network
        if let net = activeNetworkLayer, let human = humanPlayer {
            let snapshot = InputSnapshot(
                playerID: human.id,
                turnIntent: human.inputSource.turnIntent,
                jumpIntent: human.inputSource.jumpIntent,
                boostIntent: human.inputSource.boostIntent,
                frameTimestamp: engine.roundTime
            )
            net.sendInputSnapshot(snapshot)
        }

        roundManager.tick(deltaTime: dt)
        engine.tick(deltaTime: dt)
        applyState()
        trailRenderer.update(trailDatas: engine.trailDatas, players: players)

        if !humanEliminated, let human = humanPlayer {
            cameraController.update(
                trackedPosition: human.state.position,
                trackedHeading: human.state.heading,
                deltaTime: Float(dt)
            )
        }

        let aliveCount = engine.alivePlayers.count
        let roundTime = engine.roundTime
        let jumpCharge = humanPlayer?.state.jumpCharge ?? 1.0
        let boostCharge = humanPlayer?.state.boostCharge ?? 1.0
        let isBoostActive = humanPlayer?.state.isBoostActive ?? false
        DispatchQueue.main.async { [weak self] in
            self?.hudRoundTime = roundTime
            self?.hudAliveCount = aliveCount
            self?.hudJumpCharge = jumpCharge
            self?.hudBoostCharge = boostCharge
            self?.hudIsBoostActive = isBoostActive
        }
    }

    nonisolated private func applyState() {
        for player in players {
            guard let node = playerNodes[player.id] else { continue }
            let pos = player.state.position
            node.position = SCNVector3(pos.x, pos.y + Constants.playerRadius, pos.z)
            node.isHidden = !player.state.isAlive
        }
    }

    nonisolated private func updatePlayerNodes() {
        for player in players {
            guard let node = playerNodes[player.id] else { continue }
            let pos = player.state.position
            node.position = SCNVector3(pos.x, pos.y + Constants.playerRadius, pos.z)
            node.isHidden = false
        }
    }

    // MARK: - Touch forwarding

    nonisolated func handleTouchBegan(_ touch: UITouch, in view: UIView) {
        humanPlayer?.touchHandler.handleTouchBegan(touch, in: view)
    }

    nonisolated func handleTouchMoved(_ touch: UITouch, in view: UIView) {
        humanPlayer?.touchHandler.handleTouchMoved(touch, in: view)
    }

    nonisolated func handleTouchEnded(_ touch: UITouch, in view: UIView) {
        humanPlayer?.touchHandler.handleTouchEnded(touch, in: view)
    }

    nonisolated func handleTouchCancelled(_ touch: UITouch, in view: UIView) {
        humanPlayer?.touchHandler.handleTouchCancelled(touch, in: view)
    }

    // MARK: - Helpers

    nonisolated private func makeSphereNode(color: UIColor) -> SCNNode {
        let sphere = SCNSphere(radius: CGFloat(Constants.playerRadius))
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.metalness.contents = 1.0
        mat.roughness.contents = 0.1
        mat.emission.contents = color.withAlphaComponent(0.6)
        mat.lightingModel = .physicallyBased
        sphere.firstMaterial = mat
        return SCNNode(geometry: sphere)
    }
}
