import SwiftUI

struct SummaryView: View {
    let stats: MatchStats
    @EnvironmentObject var navigator: AppNavigator
    private let vm: SummaryViewModel
    private let playerIDs: [PlayerID]

    init(stats: MatchStats) {
        self.stats = stats
        self.vm = SummaryViewModel(stats: stats)
        self.playerIDs = Array(stats.winCounts.keys)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                matchHeader
                playerTable
                Spacer()
                actionFooter
            }
        }
    }

    private var matchHeader: some View {
        VStack(spacing: 8) {
            Text("MATCH OVER")
                .font(.system(size: 32, weight: .black, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 12)
            Text("ROUNDS: \(stats.roundsPlayed)  ·  TIME: \(vm.formattedDuration)")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.6))
                .tracking(2)
        }
        .padding(.top, 24)
    }

    private var playerTable: some View {
        let tableContent = buildTable()
        return tableContent
            .background(Color.cyan.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.cyan.opacity(0.2), lineWidth: 1))
            .padding(.horizontal, 32)
            .padding(.top, 16)
    }

    private func buildTable() -> some View {
        VStack(spacing: 0) {
            SummaryTableHeader()
            Divider().background(Color.cyan.opacity(0.3))
            ForEach(playerIDs.indices, id: \.self) { i in
                SummaryRow(id: playerIDs[i], index: i, vm: vm, isChamp: playerIDs[i] == stats.champion)
                Divider().background(Color.cyan.opacity(0.1))
            }
        }
    }

    private var actionFooter: some View {
        HStack(spacing: 24) {
            FuturisticButton(title: "MAIN MENU", color: .cyan.opacity(0.7), width: 160) {
                navigator.goToStart()
            }
            FuturisticButton(title: "PLAY AGAIN", color: .cyan, width: 160) {
                navigator.showMapSelect()
            }
        }
        .padding(.bottom, 32)
    }
}

struct SummaryTableHeader: View {
    var body: some View {
        HStack {
            Text("PLAYER").frame(maxWidth: .infinity, alignment: .leading)
            Text("WINS").frame(width: 60, alignment: .center)
            Text("TRAIL").frame(width: 80, alignment: .center)
            Text("AVG SURV").frame(width: 90, alignment: .center)
        }
        .font(.system(size: 11, weight: .bold, design: .monospaced))
        .foregroundColor(.cyan.opacity(0.6))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

struct SummaryRow: View {
    let id: PlayerID
    let index: Int
    let vm: SummaryViewModel
    let isChamp: Bool

    var body: some View {
        HStack {
            playerLabel
            Text("\(vm.wins(for: id))")
                .frame(width: 60, alignment: .center)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
            Text(vm.trailLength(for: id))
                .frame(width: 80, alignment: .center)
                .font(.system(size: 13, design: .monospaced))
            Text(vm.avgSurvival(for: id))
                .frame(width: 90, alignment: .center)
                .font(.system(size: 13, design: .monospaced))
        }
        .foregroundColor(rowColor)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(isChamp ? Color.yellow.opacity(0.06) : Color.clear)
    }

    private var rowColor: Color {
        isChamp ? .yellow : .cyan.opacity(0.8)
    }

    private var playerLabel: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(dotColor)
                .frame(width: 10, height: 10)
            Text(nameLabel)
                .font(.system(size: 14, weight: isChamp ? .bold : .regular, design: .monospaced))
            if isChamp {
                Text("★")
                    .foregroundColor(.yellow)
                    .neonGlow(color: .yellow, radius: 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var nameLabel: String { index == 0 ? "YOU" : "AI \(index)" }

    private var dotColor: Color {
        Color(uiColor: Constants.playerColors[index % Constants.playerColors.count])
    }
}
