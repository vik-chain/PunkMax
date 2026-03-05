import SwiftUI
import SceneKit
import UIKit

struct GameView: View {
    let config: GameConfig
    @EnvironmentObject var navigator: AppNavigator
    @StateObject private var gameCoordinator = GameSceneCoordinator()

    var body: some View {
        ZStack {
            SceneKitView(coordinator: gameCoordinator)
                .ignoresSafeArea()

            TouchInputOverlay(coordinator: gameCoordinator)
                .ignoresSafeArea()

            HUDView(coordinator: gameCoordinator)
        }
        .statusBarHidden(true)
        .onAppear {
            let networkLayer = navigator.activeNetworkLayer
            navigator.activeNetworkLayer = nil
            gameCoordinator.configure(with: config, networkLayer: networkLayer)
            gameCoordinator.onMatchEnded = { stats in
                navigator.showSummary(stats: stats)
            }
        }
        .onDisappear {
            AudioManager.shared.stopAll()
        }
    }
}

// MARK: - Touch Input Overlay

struct TouchInputOverlay: UIViewRepresentable {
    let coordinator: GameSceneCoordinator

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = true
        view.touchCoordinator = coordinator
        return view
    }

    func updateUIView(_ uiView: TouchView, context: Context) {}
}

final class TouchView: UIView {
    weak var touchCoordinator: GameSceneCoordinator?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { touchCoordinator?.handleTouchBegan($0, in: self) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { touchCoordinator?.handleTouchMoved($0, in: self) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { touchCoordinator?.handleTouchEnded($0, in: self) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { touchCoordinator?.handleTouchCancelled($0, in: self) }
    }
}

// MARK: - HUD

struct HUDView: View {
    @ObservedObject var coordinator: GameSceneCoordinator

    var body: some View {
        ZStack {
            // Score chips along top-left
            VStack {
                scoreBar
                Spacer()
            }

            // Countdown in center
            if coordinator.hudIsCountingDown {
                countdownDisplay
            }

            // Bottom row: boost left, timer center, jump right
            VStack {
                Spacer()
                HStack {
                    boostChargeIndicator
                        .padding(.leading, 20)
                        .padding(.bottom, 14)
                    Spacer()
                    timerDisplay
                        .padding(.bottom, 14)
                    Spacer()
                    jumpChargeIndicator
                        .padding(.trailing, 20)
                        .padding(.bottom, 14)
                }
            }

            // Map preview splash (shown before each round)
            if coordinator.hudShowMapPreview {
                mapPreviewOverlay
            }
        }
    }

    private var scoreBar: some View {
        HStack(spacing: 10) {
            ForEach(0..<coordinator.hudScores.count, id: \.self) { i in
                PlayerScoreChip(
                    index: i,
                    wins: i < coordinator.hudScores.count ? coordinator.hudScores[i] : 0,
                    isHuman: i == 0,
                    winsToWin: coordinator.hudWinsToWin
                )
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var timerDisplay: some View {
        let remaining = max(0, Constants.roundDuration - coordinator.hudRoundTime)
        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60
        return Text(String(format: "%d:%02d", minutes, seconds))
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(.white.opacity(0.5))
    }

    private var jumpChargeIndicator: some View {
        let charge = coordinator.hudJumpCharge
        let isReady = charge >= 1.0
        return ZStack {
            Circle()
                .stroke(Color.cyan.opacity(0.2), lineWidth: 3)
                .frame(width: 36, height: 36)
            Circle()
                .trim(from: 0, to: CGFloat(charge))
                .stroke(isReady ? Color.cyan : Color.cyan.opacity(0.6), lineWidth: 3)
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(-90))
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 16))
                .foregroundColor(isReady ? .cyan : .cyan.opacity(0.4))
        }
        .neonGlow(color: .cyan, radius: isReady ? 6 : 0)
    }

    private var boostChargeIndicator: some View {
        let charge = coordinator.hudBoostCharge
        let isActive = coordinator.hudIsBoostActive
        let isReady = charge >= 1.0
        let color = Color.orange
        return ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 3)
                .frame(width: 36, height: 36)
            Circle()
                .trim(from: 0, to: CGFloat(isActive ? 1.0 : charge))
                .stroke(isActive ? color : (isReady ? color : color.opacity(0.6)), lineWidth: 3)
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(-90))
            Image(systemName: "bolt.fill")
                .font(.system(size: 16))
                .foregroundColor(isActive ? color : (isReady ? color : color.opacity(0.4)))
        }
        .neonGlow(color: color, radius: (isReady || isActive) ? 6 : 0)
    }

    private var countdownDisplay: some View {
        Text("\(coordinator.hudCountdown)")
            .font(.system(size: 96, weight: .black, design: .monospaced))
            .foregroundColor(.cyan)
            .neonGlow(color: .cyan, radius: 24)
            .animation(.easeOut(duration: 0.3), value: coordinator.hudCountdown)
    }

    private var mapPreviewOverlay: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            if let mapType = coordinator.hudCurrentMap {
                VStack(spacing: 14) {
                    Image(systemName: mapType.iconName)
                        .font(.system(size: 60))
                        .foregroundColor(.cyan)
                    Text(mapType.displayName.uppercased())
                        .font(.system(size: 28, weight: .black, design: .monospaced))
                        .foregroundColor(.cyan)
                        .neonGlow(color: .cyan, radius: 8)
                    Text(mapType.description)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.cyan.opacity(0.65))
                }
                .multilineTextAlignment(.center)
            }
        }
        .transition(.opacity.animation(.easeInOut(duration: 0.3)))
    }
}

// MARK: - Player Score Chip

struct PlayerScoreChip: View {
    let index: Int
    let wins: Int
    let isHuman: Bool
    let winsToWin: Int

    private var chipColor: Color {
        Color(uiColor: Constants.playerColors[index % Constants.playerColors.count])
    }

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(chipColor)
                .frame(width: 7, height: 7)
            Text(isHuman ? "YOU" : "AI\(index)")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(chipColor)
            // Win pips
            HStack(spacing: 3) {
                ForEach(0..<winsToWin, id: \.self) { w in
                    Circle()
                        .fill(w < wins ? chipColor : chipColor.opacity(0.2))
                        .frame(width: 6, height: 6)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(chipColor.opacity(0.1))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(chipColor.opacity(0.3), lineWidth: 1))
    }
}
