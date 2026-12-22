import SwiftUI

struct DotMatrixBackgroundView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        let shouldAnimate = settings.shouldShowAnimatedCanvas && settings.driftSpeed > 0.01

        ZStack {
            baseSurfaceGradient

            if settings.shouldShowAnimatedCanvas {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !shouldAnimate)) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate * settings.driftSpeed
                    Canvas(rendersAsynchronously: true) { context, size in
                        switch settings.backgroundStyle {
                        case .dotClouds:
                            drawDotClouds(context: &context, size: size, time: time)
                        case .terminalGrid:
                            drawTerminalGrid(context: &context, size: size, time: time)
                        case .pureMatteBlack:
                            break
                        }
                    }
                    .drawingGroup(opaque: false)
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var baseSurfaceGradient: some View {
        if settings.backgroundStyle == .pureMatteBlack || !settings.dotCloudsEnabled {
            Color(red: 0.027, green: 0.035, blue: 0.047)
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.043, green: 0.059, blue: 0.078), // #0B0F14
                    Color(red: 0.055, green: 0.075, blue: 0.102),
                    Color(red: 0.067, green: 0.086, blue: 0.114)  // #11161D
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay {
                RadialGradient(
                    colors: [
                        settings.accentColor.opacity(0.16),
                        Color.clear
                    ],
                    center: .topTrailing,
                    startRadius: 20,
                    endRadius: 420
                )
            }
            .overlay {
                RadialGradient(
                    colors: [
                        Color(red: 0.063, green: 0.204, blue: 0.651).opacity(0.10), // Egyptian Blue #1034A6
                        Color.clear
                    ],
                    center: .bottomLeading,
                    startRadius: 10,
                    endRadius: 380
                )
            }
        }
    }

    private func drawDotClouds(context: inout GraphicsContext, size: CGSize, time: Double) {
        let baseOpacity = max(0.0, min(1.0, settings.dotOpacity))
        guard baseOpacity > 0.005 else { return }

        let accent = settings.accentTheme.rgbComponents
        let neutralColor = Color(red: 0.72, green: 0.80, blue: 0.92)
        let accentTint = Color(red: accent.r, green: accent.g, blue: accent.b)

        // Layer 1: Subtle ambient micro-dot halftone matrix with slow horizontal cloud drift
        let spacing: CGFloat = 18.0
        let cols = Int(ceil(size.width / spacing)) + 2
        let rows = Int(ceil(size.height / spacing)) + 2

        let driftA = time * 0.20
        let driftB = time * 0.11
        let pulse = 0.88 + 0.12 * sin(time * 0.65)

        var neutralPath = Path()
        var cloudAccentPath = Path()
        var cloudBrightPath = Path()

        for row in 0..<rows {
            let y = CGFloat(row) * spacing
            let ny = Double(y / max(size.height, 1.0))

            for col in 0..<cols {
                let x = CGFloat(col) * spacing
                let nx = Double(x / max(size.width, 1.0))

                // Overlapping horizontal drifting dot-matrix cloud formations
                let wave1 = sin((nx * 3.8 - driftA) + cos(ny * 2.7 + driftB * 0.4) * 1.1)
                let wave2 = cos((nx * 2.4 - driftB * 1.3) - (ny * 4.2 + sin(driftA * 0.5) * 0.8))
                let wave3 = sin((nx * 6.0 + ny * 3.1) - driftA * 0.7)

                let cloudDensity = max(0.0, min(1.0, (wave1 * 0.48 + wave2 * 0.36 + wave3 * 0.16 + 0.82) * 0.56))

                if cloudDensity < 0.28 {
                    let r: CGFloat = 0.85
                    neutralPath.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                } else if cloudDensity < 0.68 {
                    let r = CGFloat(0.95 + (cloudDensity - 0.28) * 2.15)
                    cloudAccentPath.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                } else {
                    let r = CGFloat(1.75 + (cloudDensity - 0.68) * 2.6)
                    cloudBrightPath.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                }
            }
        }

        context.fill(neutralPath, with: .color(neutralColor.opacity(baseOpacity * 0.16 * pulse)))
        context.fill(cloudAccentPath, with: .color(accentTint.opacity(baseOpacity * 0.42 * pulse)))
        context.fill(cloudBrightPath, with: .color(Color.white.opacity(baseOpacity * 0.34 * pulse)))
    }

    private func drawTerminalGrid(context: inout GraphicsContext, size: CGSize, time: Double) {
        let baseOpacity = max(0.0, min(1.0, settings.dotOpacity))
        guard baseOpacity > 0.005 else { return }

        let accent = settings.accentTheme.rgbComponents
        let accentColor = Color(red: accent.r, green: accent.g, blue: accent.b)
        let spacing: CGFloat = 28.0

        var linesPath = Path()
        var x: CGFloat = 0
        while x <= size.width {
            linesPath.move(to: CGPoint(x: x, y: 0))
            linesPath.addLine(to: CGPoint(x: x, y: size.height))
            x += spacing
        }
        var y: CGFloat = 0
        while y <= size.height {
            linesPath.move(to: CGPoint(x: 0, y: y))
            linesPath.addLine(to: CGPoint(x: size.width, y: y))
            y += spacing
        }

        context.stroke(linesPath, with: .color(Color.white.opacity(baseOpacity * 0.10)), lineWidth: 0.5)

        // Subtle intersection dots pulsing along a slow scan wave
        let scanY = ((time * 0.06).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0) * Double(size.height)
        var baseDots = Path()
        var activeDots = Path()

        var gy: CGFloat = 0
        while gy <= size.height {
            let dist = abs(Double(gy) - scanY)
            let isBand = dist < 96.0
            var gx: CGFloat = 0
            while gx <= size.width {
                let r: CGFloat = isBand ? 1.55 : 0.95
                let rect = CGRect(x: gx - r, y: gy - r, width: r * 2, height: r * 2)
                if isBand {
                    activeDots.addEllipse(in: rect)
                } else {
                    baseDots.addEllipse(in: rect)
                }
                gx += spacing
            }
            gy += spacing
        }

        context.fill(baseDots, with: .color(Color.white.opacity(baseOpacity * 0.22)))
        context.fill(activeDots, with: .color(accentColor.opacity(baseOpacity * 0.55)))
    }
}
