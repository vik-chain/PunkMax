import SwiftUI

struct MapSelectionView: View {
    @EnvironmentObject var navigator: AppNavigator
    @State private var vm = MapSelectionViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                header.padding(.top, 24)
                mapCards.padding(.top, 20)
                bottomBar.padding(.bottom, 20)
            }
        }
    }

    private var header: some View {
        HStack {
            Button {
                navigator.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.cyan)
                    .font(.title3)
            }
            .padding(.leading, 24)
            Spacer()
            Text("SELECT MAP")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 8)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var mapCards: some View {
        HStack(spacing: 16) {
            ForEach(MapType.allCases) { mapType in
                MapCard(mapType: mapType, isSelected: vm.selectedMap == mapType) {
                    vm.selectedMap = mapType
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private var bottomBar: some View {
        HStack(spacing: 32) {
            VStack(alignment: .leading, spacing: 16) {
                difficultySelector
                multiplayerSelector
            }
            Spacer()
            FuturisticButton(title: "LAUNCH", color: .cyan, width: 160) {
                navigator.startConnecting(config: vm.buildConfig())
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 20)
    }

    private var difficultySelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DIFFICULTY")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.6))
                .tracking(3)
            DifficultyPicker(selected: $vm.selectedDifficulty)
        }
    }

    private var multiplayerSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MULTIPLAYER")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.6))
                .tracking(3)
            MultiplayerPicker(selected: $vm.multiplayerMode)
        }
    }
}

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

struct MapCard: View {
    let mapType: MapType
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            cardContent
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isSelected)
    }

    private var cardContent: some View {
        VStack(spacing: 12) {
            Image(systemName: mapType.iconName)
                .font(.system(size: 36))
                .foregroundColor(isSelected ? .black : .cyan)
                .frame(height: 50)
            Text(mapType.displayName.uppercased())
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(isSelected ? .black : .cyan)
            Text(mapType.description)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(isSelected ? .black.opacity(0.7) : .cyan.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 160)
        .background(isSelected ? Color.cyan : Color.cyan.opacity(0.06))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(isSelected ? Color.cyan : Color.cyan.opacity(0.3), lineWidth: isSelected ? 2 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .neonGlow(color: .cyan, radius: isSelected ? 12 : 4)
    }
}
