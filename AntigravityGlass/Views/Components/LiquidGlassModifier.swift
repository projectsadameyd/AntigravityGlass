import SwiftUI

struct LiquidGlassModifier<S: InsettableShape>: ViewModifier {
    var tint: Color
    var intensity: Double
    var shape: S
    var interactive: Bool

    func body(content: Content) -> some View {
        let clamped = max(0.0, min(1.0, intensity))
        let slateBase = Color(red: 0.043, green: 0.059, blue: 0.078)
        let slateElevated = Color(red: 0.067, green: 0.086, blue: 0.114)

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    .regular.tint(tint.opacity(0.08 + clamped * 0.14)).interactive(interactive),
                    in: shape
                )
                .overlay(
                    shape
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.22 * (0.65 + clamped * 0.35)),
                                    Color.white.opacity(0.10),
                                    tint.opacity(0.20)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.75
                        )
                )
                .shadow(color: Color.black.opacity(0.32), radius: 18, x: 0, y: 10)
        } else {
            fallbackGlass(content: content, clamped: clamped, slateBase: slateBase, slateElevated: slateElevated)
        }
        #else
        fallbackGlass(content: content, clamped: clamped, slateBase: slateBase, slateElevated: slateElevated)
        #endif
    }

    @ViewBuilder
    private func fallbackGlass(content: Content, clamped: Double, slateBase: Color, slateElevated: Color) -> some View {
        content
            .background {
                ZStack {
                    shape
                        .fill(.ultraThinMaterial)
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    slateElevated.opacity(0.38 + clamped * 0.28),
                                    slateBase.opacity(0.46 + clamped * 0.30)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    shape
                        .fill(tint.opacity(0.06 + clamped * 0.08))
                    // Subtle top specular sheen
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.12 * clamped),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            }
            .overlay(
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.22 * (0.6 + clamped * 0.4)),
                                Color.white.opacity(0.14),
                                tint.opacity(0.16)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            )
            .shadow(color: Color.black.opacity(0.42), radius: 20, x: 0, y: 10)
    }
}

extension View {
    func liquidGlass<S: InsettableShape>(
        tint: Color = Color(red: 0.063, green: 0.204, blue: 0.651),
        intensity: Double = 0.78,
        in shape: S = Capsule(),
        interactive: Bool = true
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                tint: tint,
                intensity: intensity,
                shape: shape,
                interactive: interactive
            )
        )
    }
}
