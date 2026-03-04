import SwiftUI

struct StartView: View {
    @EnvironmentObject var navigator: AppNavigator

    @State private var pulseScale: CGFloat = 1.0
    @State private var gridOffset: CGFloat = 0
    @State private var titleOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            gridBackground
            VStack(spacing: 40) {
                Spacer()
                titleSection
                Spacer()
                FuturisticButton(title: "START", color: .cyan, width: 200) {
                    navigator.showMapSelect()
                }
                .padding(.bottom, 60)
            }
        }
        .onAppear {
            withAnimation(.easeIn(duration: 0.8)) { titleOpacity = 1 }
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { gridOffset = 60 }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { pulseScale = 1.08 }
        }
    }

    private var gridBackground: some View {
        Canvas { ctx, size in
            let spacing: CGFloat = 40
            let offset = gridOffset.truncatingRemainder(dividingBy: spacing)
            ctx.opacity = 0.15

            var x: CGFloat = -spacing + offset
            while x < size.width + spacing {
                let path = Path { p in
                    p.move(to: CGPoint(x: x, y: 0))
                    p.addLine(to: CGPoint(x: x, y: size.height))
                }
                ctx.stroke(path, with: .color(.cyan), lineWidth: 0.5)
                x += spacing
            }
            var y: CGFloat = -spacing + offset
            while y < size.height + spacing {
                let path = Path { p in
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                }
                ctx.stroke(path, with: .color(.cyan), lineWidth: 0.5)
                y += spacing
            }
        }
        .ignoresSafeArea()
    }

    private var titleSection: some View {
        VStack(spacing: 12) {
            Text("PUNKMAX")
                .font(.system(size: 64, weight: .black, design: .monospaced))
                .foregroundColor(.cyan)
                .neonGlow(color: .cyan, radius: 16)
                .scaleEffect(pulseScale)
                .opacity(titleOpacity)

            Text("SURVIVE OR BE ERASED")
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundColor(.cyan.opacity(0.7))
                .tracking(6)
                .opacity(titleOpacity)
        }
    }
}
