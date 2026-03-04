import AVFoundation

final class AudioManager {
    static let shared = AudioManager()

    private var players: [SoundEffect: [AVAudioPlayer]] = [:]
    private let poolSize = 3

    private init() {
        preload()
    }

    private func preload() {
        for effect in SoundEffect.allCases {
            guard let url = Bundle.main.url(forResource: effect.fileName, withExtension: effect.fileExtension) else {
                continue
            }
            var pool: [AVAudioPlayer] = []
            for _ in 0..<(effect.loops ? 1 : poolSize) {
                if let p = try? AVAudioPlayer(contentsOf: url) {
                    p.volume = effect.volume
                    p.numberOfLoops = effect.loops ? -1 : 0
                    p.prepareToPlay()
                    pool.append(p)
                }
            }
            players[effect] = pool
        }
    }

    func play(_ effect: SoundEffect) {
        guard let pool = players[effect] else { return }
        if effect.loops {
            if pool.first?.isPlaying == false { pool.first?.play() }
            return
        }
        // Find an idle player in the pool
        if let idle = pool.first(where: { !$0.isPlaying }) {
            idle.play()
        } else {
            // Grab first player and restart
            pool.first?.stop()
            pool.first?.currentTime = 0
            pool.first?.play()
        }
    }

    func stop(_ effect: SoundEffect) {
        players[effect]?.forEach { $0.stop() }
    }

    func stopAll() {
        players.values.forEach { $0.forEach { $0.stop() } }
    }
}
