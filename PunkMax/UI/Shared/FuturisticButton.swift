import SwiftUI

struct FuturisticButtonStyle: ButtonStyle {
    var color: Color = .cyan
    var width: CGFloat? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold, design: .monospaced))
            .foregroundColor(color)
            .padding(.horizontal, 28)
            .padding(.vertical, 14)
            .frame(width: width)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(color, lineWidth: 1.5)
                    )
            )
            .neonGlow(color: color, radius: configuration.isPressed ? 14 : 8)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct FuturisticButton: View {
    let title: String
    var color: Color = .cyan
    var width: CGFloat? = nil
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(FuturisticButtonStyle(color: color, width: width))
    }
}
