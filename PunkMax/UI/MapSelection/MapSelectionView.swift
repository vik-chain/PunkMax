import SwiftUI

struct MapSelectionView: View {
    @EnvironmentObject var navigator: AppNavigator
    @State private var vm = MapSelectionViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Spacer()
                settingsBlock
                Spacer()
                launchRow
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 32)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button {
                navigator.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.cyan)
                    .font(.title3)
            }
            Spacer()
            Text("GAME SETTINGS")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 8)
            Spacer()
            Color.clear.frame(width: 28, height: 28)
        }
    }

    // MARK: - Settings rows

    private var settingsBlock: some View {
        VStack(spacing: 20) {
            SettingRow(label: "MATCH") {
                MatchLengthPicker(selected: $vm.matchLength)
            }
            SettingRow(label: "DIFFICULTY") {
                DifficultyPicker(selected: $vm.selectedDifficulty)
            }
            SettingRow(label: "MULTIPLAYER") {
                MultiplayerPicker(selected: $vm.multiplayerMode)
            }
        }
    }

    // MARK: - Launch

    private var launchRow: some View {
        HStack {
            Spacer()
            FuturisticButton(title: "LAUNCH", color: .cyan, width: 160) {
                navigator.startConnecting(config: vm.buildConfig())
            }
        }
    }
}

// MARK: - SettingRow

private struct SettingRow<Picker: View>: View {
    let label: String
    @ViewBuilder let picker: () -> Picker

    var body: some View {
        HStack(spacing: 24) {
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.6))
                .tracking(3)
                .frame(width: 90, alignment: .leading)
            picker()
            Spacer()
        }
    }
}

// MARK: - MatchLengthPicker

struct MatchLengthPicker: View {
    @Binding var selected: MatchLength

    var body: some View {
        HStack(spacing: 0) {
            lengthButton(.single)
            Rectangle().fill(Color.cyan.opacity(0.4)).frame(width: 1, height: 30)
            lengthButton(.bestOf3)
            Rectangle().fill(Color.cyan.opacity(0.4)).frame(width: 1, height: 30)
            lengthButton(.bestOf5)
        }
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.cyan.opacity(0.5), lineWidth: 1))
    }

    private func lengthButton(_ length: MatchLength) -> some View {
        let isSelected = selected == length
        return Button {
            selected = length
        } label: {
            Text(length.rawValue.uppercased())
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(isSelected ? .black : .cyan)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.cyan : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - MultiplayerPicker

struct MultiplayerPicker: View {
    @Binding var selected: MultiplayerMode

    private let modes: [(MultiplayerMode, String)] = [
        (.none,   "SOLO"),
        (.local,  "LOCAL"),
        (.online, "ONLINE"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(modes.indices, id: \.self) { i in
                let (mode, label) = modes[i]
                modeButton(mode: mode, label: label)
                if i < modes.count - 1 {
                    Rectangle()
                        .fill(Color.cyan.opacity(0.4))
                        .frame(width: 1, height: 30)
                }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.cyan.opacity(0.5), lineWidth: 1))
    }

    private func modeButton(mode: MultiplayerMode, label: String) -> some View {
        let isSelected = selected == mode
        return Button {
            selected = mode
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(isSelected ? .black : .cyan)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.cyan : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - DifficultyPicker

struct DifficultyPicker: View {
    @Binding var selected: AIDifficulty

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AIDifficulty.allCases) { diff in
                diffButton(diff)
                if diff != AIDifficulty.allCases.last {
                    Rectangle()
                        .fill(Color.cyan.opacity(0.4))
                        .frame(width: 1, height: 30)
                }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.cyan.opacity(0.5), lineWidth: 1))
    }

    private func diffButton(_ diff: AIDifficulty) -> some View {
        let isSelected = selected == diff
        return Button {
            selected = diff
        } label: {
            Text(diff.rawValue.uppercased())
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(isSelected ? .black : .cyan)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.cyan : Color.clear)
        }
        .buttonStyle(.plain)
    }
}
