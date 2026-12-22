import SwiftUI

struct DotMatrixBackgroundView: View {
    @ObservedObject var settings: AppSettings

    private struct CloudLobe {
        let dx: Double // fraction of cloud width
        let dy: Double // fraction of cloud height
        let radius: Double // fraction of cloud width
    }

    private struct CumulusCloudPreset {
        let yFraction: Double
        let startXFraction: Double
        let width: Double
        let height: Double
        let layer: Int // 0 = far, 1 = mid, 2 = foreground
        let lobes: [CloudLobe]
    }

    /// 11 sculpted flat-bottomed cumulus formations spread across 3 parallax depth layers.
    private static let cloudPresets: [CumulusCloudPreset] = [
        // Far background layer (smaller, gentler drift)
        CumulusCloudPreset(
            yFraction: 0.11, startXFraction: 0.16, width: 140, height: 52, layer: 0,
            lobes: [
                CloudLobe(dx: -0.30, dy: 0.22, radius: 0.22),
                CloudLobe(dx: -0.10, dy: -0.02, radius: 0.30),
                CloudLobe(dx: 0.14, dy: 0.05, radius: 0.27),
                CloudLobe(dx: 0.34, dy: 0.25, radius: 0.20)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.27, startXFraction: 0.78, width: 162, height: 58, layer: 0,
            lobes: [
                CloudLobe(dx: -0.34, dy: 0.24, radius: 0.20),
                CloudLobe(dx: -0.12, dy: 0.03, radius: 0.29),
                CloudLobe(dx: 0.10, dy: -0.06, radius: 0.32),
                CloudLobe(dx: 0.32, dy: 0.22, radius: 0.22)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.56, startXFraction: 0.22, width: 150, height: 54, layer: 0,
            lobes: [
                CloudLobe(dx: -0.32, dy: 0.24, radius: 0.21),
                CloudLobe(dx: -0.08, dy: -0.04, radius: 0.31),
                CloudLobe(dx: 0.16, dy: 0.06, radius: 0.26),
                CloudLobe(dx: 0.34, dy: 0.25, radius: 0.19)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.80, startXFraction: 0.84, width: 146, height: 52, layer: 0,
            lobes: [
                CloudLobe(dx: -0.30, dy: 0.22, radius: 0.22),
                CloudLobe(dx: -0.06, dy: -0.05, radius: 0.31),
                CloudLobe(dx: 0.18, dy: 0.08, radius: 0.25),
                CloudLobe(dx: 0.35, dy: 0.24, radius: 0.19)
            ]
        ),

        // Mid depth layer (distinct sculpted cumulus silhouettes)
        CumulusCloudPreset(
            yFraction: 0.19, startXFraction: 0.42, width: 196, height: 74, layer: 1,
            lobes: [
                CloudLobe(dx: -0.36, dy: 0.25, radius: 0.19),
                CloudLobe(dx: -0.18, dy: 0.08, radius: 0.26),
                CloudLobe(dx: 0.00, dy: -0.08, radius: 0.33),
                CloudLobe(dx: 0.20, dy: 0.04, radius: 0.28),
                CloudLobe(dx: 0.37, dy: 0.24, radius: 0.20)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.41, startXFraction: 0.90, width: 210, height: 80, layer: 1,
            lobes: [
                CloudLobe(dx: -0.38, dy: 0.24, radius: 0.19),
                CloudLobe(dx: -0.16, dy: 0.02, radius: 0.28),
                CloudLobe(dx: 0.06, dy: -0.10, radius: 0.34),
                CloudLobe(dx: 0.24, dy: 0.06, radius: 0.26),
                CloudLobe(dx: 0.40, dy: 0.26, radius: 0.18)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.67, startXFraction: 0.10, width: 192, height: 72, layer: 1,
            lobes: [
                CloudLobe(dx: -0.36, dy: 0.25, radius: 0.19),
                CloudLobe(dx: -0.14, dy: -0.02, radius: 0.30),
                CloudLobe(dx: 0.08, dy: 0.04, radius: 0.28),
                CloudLobe(dx: 0.26, dy: 0.10, radius: 0.24),
                CloudLobe(dx: 0.40, dy: 0.26, radius: 0.18)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.89, startXFraction: 0.56, width: 204, height: 74, layer: 1,
            lobes: [
                CloudLobe(dx: -0.36, dy: 0.25, radius: 0.20),
                CloudLobe(dx: -0.14, dy: 0.04, radius: 0.29),
                CloudLobe(dx: 0.10, dy: -0.08, radius: 0.33),
                CloudLobe(dx: 0.30, dy: 0.10, radius: 0.24),
                CloudLobe(dx: 0.42, dy: 0.26, radius: 0.17)
            ]
        ),

        // Foreground layer (crisp detailed pixel-dot clouds drifting gently across the matrix)
        CumulusCloudPreset(
            yFraction: 0.33, startXFraction: 0.24, width: 228, height: 86, layer: 2,
            lobes: [
                CloudLobe(dx: -0.40, dy: 0.25, radius: 0.18),
                CloudLobe(dx: -0.22, dy: 0.06, radius: 0.26),
                CloudLobe(dx: -0.02, dy: -0.10, radius: 0.34),
                CloudLobe(dx: 0.18, dy: -0.02, radius: 0.29),
                CloudLobe(dx: 0.34, dy: 0.14, radius: 0.22),
                CloudLobe(dx: 0.44, dy: 0.26, radius: 0.16)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.52, startXFraction: 0.66, width: 244, height: 92, layer: 2,
            lobes: [
                CloudLobe(dx: -0.40, dy: 0.26, radius: 0.17),
                CloudLobe(dx: -0.20, dy: 0.02, radius: 0.27),
                CloudLobe(dx: 0.02, dy: -0.12, radius: 0.35),
                CloudLobe(dx: 0.22, dy: 0.02, radius: 0.29),
                CloudLobe(dx: 0.38, dy: 0.20, radius: 0.20),
                CloudLobe(dx: 0.46, dy: 0.28, radius: 0.14)
            ]
        ),
        CumulusCloudPreset(
            yFraction: 0.75, startXFraction: 0.36, width: 218, height: 82, layer: 2,
            lobes: [
                CloudLobe(dx: -0.38, dy: 0.25, radius: 0.18),
                CloudLobe(dx: -0.18, dy: 0.05, radius: 0.27),
                CloudLobe(dx: 0.04, dy: -0.09, radius: 0.34),
                CloudLobe(dx: 0.24, dy: 0.05, radius: 0.26),
                CloudLobe(dx: 0.40, dy: 0.24, radius: 0.18)
            ]
        )
    ]

    private static let bayer2x2: [[Double]] = [
        [0.125, 0.625],
        [0.875, 0.375]
    ]

    var body: some View {
        let shouldAnimate = settings.shouldShowAnimatedCanvas && settings.driftSpeed > 0.01

        ZStack {
            baseSkyGradient

            if settings.shouldShowAnimatedCanvas {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !shouldAnimate)) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate * settings.driftSpeed
                    Canvas(rendersAsynchronously: true) { context, size in
                        switch settings.backgroundStyle {
                        case .dotClouds:
                            drawCumulusDotClouds(context: &context, size: size, time: time)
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
    private var baseSkyGradient: some View {
        if settings.backgroundStyle == .pureMatteBlack || !settings.dotCloudsEnabled {
            Color(red: 0.039, green: 0.047, blue: 0.059)
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.051, green: 0.063, blue: 0.078), // #0D1014
                    Color(red: 0.063, green: 0.075, blue: 0.094),
                    Color(red: 0.075, green: 0.086, blue: 0.110)  // #13161C
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .overlay {
                if settings.tintCloudsWithAccent {
                    RadialGradient(
                        colors: [
                            settings.accentColor.opacity(0.11),
                            Color.clear
                        ],
                        center: .topTrailing,
                        startRadius: 20,
                        endRadius: 380
                    )
                }
            }
        }
    }

    /// Renders sculpted flat-bottomed cumulus clouds on a stationary uniform micro-dot halftone matrix.
    /// Dots stay locked to integer grid cells while each cloud silhouette glides seamlessly across.
    private func drawCumulusDotClouds(context: inout GraphicsContext, size: CGSize, time: Double) {
        let opacity = max(0.0, min(1.0, settings.dotOpacity))
        let density = max(0.0, min(1.0, settings.cloudDensity))
        guard opacity > 0.01, density > 0.01 else { return }

        let gridStep: Double = 5.0
        let width = Double(size.width)
        let height = Double(size.height)

        var faintPath = Path()
        var midPath = Path()
        var brightPath = Path()

        let activeCount = max(3, Int(round(Double(Self.cloudPresets.count) * (0.35 + density * 0.65))))
        let layerSpeeds: [Double] = [6.5, 11.5, 18.0]
        let layerBaseOpacity: [Double] = [0.46, 0.72, 1.0]

        for idx in 0..<min(activeCount, Self.cloudPresets.count) {
            let cloud = Self.cloudPresets[idx]
            let margin = cloud.width * 0.85
            let wrapSpan = width + margin * 2.0
            let rawX = cloud.startXFraction * wrapSpan + time * layerSpeeds[cloud.layer]
            let wrapped = rawX.truncatingRemainder(dividingBy: wrapSpan)
            let cx = (wrapped < 0 ? wrapped + wrapSpan : wrapped) - margin
            let cy = cloud.yFraction * height + sin(time * 0.28 + Double(idx) * 1.4) * 4.0

            let halfW = cloud.width * 0.56
            let topY = cy - cloud.height * 0.66
            let bottomCutY = cy + cloud.height * 0.34

            let colStart = max(0, Int(floor((cx - halfW) / gridStep)))
            let colEnd = min(Int(ceil(width / gridStep)), Int(ceil((cx + halfW) / gridStep)))
            let rowStart = max(0, Int(floor(topY / gridStep)))
            let rowEnd = min(Int(ceil(height / gridStep)), Int(ceil(bottomCutY / gridStep)))

            guard colStart <= colEnd, rowStart <= rowEnd else { continue }

            let layerWeight = layerBaseOpacity[cloud.layer]
            let dotRadius: CGFloat = cloud.layer == 2 ? 1.05 : (cloud.layer == 1 ? 0.92 : 0.78)
            let dotDiameter = dotRadius * 2.0

            for row in rowStart...rowEnd {
                let py = Double(row) * gridStep
                let distFromBase = bottomCutY - py
                if distFromBase < 0 { continue }

                // Gentle flat-bottomed cumulus edge fade
                let baseFade = min(1.0, max(0.0, distFromBase / (cloud.height * 0.14)))

                for col in colStart...colEnd {
                    let px = Double(col) * gridStep

                    // Evaluate union of circular cumulus lobes
                    var bestLobeLum = 0.0
                    var inside = false
                    for lobe in cloud.lobes {
                        let lx = cx + lobe.dx * cloud.width
                        let ly = cy + lobe.dy * cloud.height
                        let lr = lobe.radius * cloud.width
                        let dx = px - lx
                        let dy = py - ly
                        let distSq = dx * dx + dy * dy
                        let rSq = lr * lr
                        if distSq <= rSq {
                            inside = true
                            let radial = 1.0 - (distSq / rSq)
                            // Brighter along upper ridge, soft halftone decay along lower underside
                            let heightBoost = min(1.0, max(0.0, (bottomCutY - py) / (cloud.height * 0.92)))
                            let lum = (radial * 0.62 + heightBoost * 0.52)
                            if lum > bestLobeLum {
                                bestLobeLum = lum
                            }
                        }
                    }

                    guard inside else { continue }

                    // Horizontal wispy taper near far left/right tips
                    let edgeTaper = 1.0 - max(0.0, (abs(px - cx) - cloud.width * 0.34) / (cloud.width * 0.22))
                    let intensity = min(1.0, max(0.0, bestLobeLum * baseFade * max(0.15, edgeTaper) * layerWeight))
                    guard intensity > 0.12 else { continue }

                    // Ordered 2x2 Bayer dither for authentic retro-modern micro-dot edges
                    let threshold = Self.bayer2x2[row & 1][col & 1]
                    if intensity < 0.36 && intensity * 2.1 < threshold {
                        continue
                    }

                    let rect = CGRect(
                        x: CGFloat(px) - dotRadius,
                        y: CGFloat(py) - dotRadius,
                        width: dotDiameter,
                        height: dotDiameter
                    )

                    if intensity < 0.44 {
                        faintPath.addEllipse(in: rect)
                    } else if intensity < 0.72 {
                        midPath.addEllipse(in: rect)
                    } else {
                        brightPath.addEllipse(in: rect)
                    }
                }
            }
        }

        let baseColor: Color
        let highlightColor: Color
        if settings.tintCloudsWithAccent {
            baseColor = settings.accentColor
            highlightColor = settings.accentHighlightColor
        } else {
            // Crisp cool monochrome silver-gray matching IMG_9753.jpeg
            baseColor = Color(red: 0.66, green: 0.70, blue: 0.76)
            highlightColor = Color(red: 0.86, green: 0.89, blue: 0.94)
        }

        context.fill(faintPath, with: .color(baseColor.opacity(opacity * 0.24)))
        context.fill(midPath, with: .color(baseColor.opacity(opacity * 0.48)))
        context.fill(brightPath, with: .color(highlightColor.opacity(opacity * 0.74)))
    }

    private func drawTerminalGrid(context: inout GraphicsContext, size: CGSize, time: Double) {
        let baseOpacity = max(0.0, min(1.0, settings.dotOpacity))
        guard baseOpacity > 0.005 else { return }

        let dotColor = settings.tintCloudsWithAccent
            ? settings.accentHighlightColor
            : Color(red: 0.78, green: 0.82, blue: 0.88)
        let spacing: CGFloat = 24.0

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

        context.stroke(linesPath, with: .color(Color.white.opacity(baseOpacity * 0.08)), lineWidth: 0.5)

        let scanY = ((time * 0.055).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0) * Double(size.height)
        var baseDots = Path()
        var activeDots = Path()

        var gy: CGFloat = 0
        while gy <= size.height {
            let isBand = abs(Double(gy) - scanY) < 88.0
            var gx: CGFloat = 0
            while gx <= size.width {
                let r: CGFloat = isBand ? 1.4 : 0.85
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

        context.fill(baseDots, with: .color(Color.white.opacity(baseOpacity * 0.20)))
        context.fill(activeDots, with: .color(dotColor.opacity(baseOpacity * 0.55)))
    }
}
