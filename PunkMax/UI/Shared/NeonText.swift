import SwiftUI

struct NeonText: ViewModifier {
    var color: Color
    var radius: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.9), radius: radius * 0.4)
            .shadow(color: color.opacity(0.7), radius: radius)
            .shadow(color: color.opacity(0.5), radius: radius * 1.5)
    }
}

extension View {
    func neonGlow(color: Color = .cyan, radius: CGFloat = 8) -> some View {
        modifier(NeonText(color: color, radius: radius))
    }
}
