import SwiftUI
import Combine

final class AppNavigator: ObservableObject {
    @Published var screen: AppScreen = .start

    func showMapSelect() {
        screen = .mapSelect
    }

    func startGame(config: GameConfig) {
        screen = .game(config)
    }

    func showSummary(stats: MatchStats) {
        screen = .summary(stats)
    }

    func goToStart() {
        screen = .start
    }

    func goBack() {
        switch screen {
        case .mapSelect: screen = .start
        case .game:      screen = .mapSelect
        case .summary:   screen = .start
        default:         break
        }
    }
}

struct AppNavigatorView: View {
    @StateObject private var navigator = AppNavigator()

    var body: some View {
        Group {
            switch navigator.screen {
            case .start:
                StartView()
                    .transition(.opacity)

            case .mapSelect:
                MapSelectionView()
                    .transition(.opacity)

            case .game(let config):
                GameView(config: config)
                    .transition(.opacity)

            case .summary(let stats):
                SummaryView(stats: stats)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: navigator.screen)
        .environmentObject(navigator)
    }
}
