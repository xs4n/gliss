import SwiftUI

/// Adaptive Light & Dark Liquid Glass Kinetic Curve Oscilloscope
/// Visualizes discrete wheel notches vs. the smooth Warm-Amber -> Glacial-Blue Trackpad Inertia curve.
struct SmoothCurveStage: View {
    @Environment(\.colorScheme) private var colorScheme
    let config: SmoothScrollConfig
    let liveVelocity: Double

    @State private var isAppActive: Bool = NSApp.isActive

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)

        VStack(spacing: 14) {
            TimelineView(.animation(minimumInterval: liveVelocity > 1 ? (1.0 / 60.0) : (1.0 / 30.0), paused: !isAppActive)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let cycleDuration = max(1.4, (config.durationMs / 1000.0) * 6.5)
                let idlePhase = (t.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration
                let velNorm = min(1.0, liveVelocity / 1800.0)

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, size in
                        let padL: CGFloat = 14
                        let padR: CGFloat = 14
                        let padT: CGFloat = 28
                        let padB: CGFloat = 24
                        let plotW = max(1, size.width - padL - padR)
                        let plotH = max(1, size.height - padT - padB)

                        // Subtle architectural grid
                        let cols = 6
                        let rows = 4
                        let gridColor = p.isDark ? Color.white : Color.black
                        for c in 0...cols {
                            let x = padL + plotW * CGFloat(c) / CGFloat(cols)
                            var line = Path()
                            line.move(to: CGPoint(x: x, y: padT))
                            line.addLine(to: CGPoint(x: x, y: padT + plotH))
                            ctx.stroke(line, with: .color(gridColor.opacity(c == 0 || c == cols ? 0.09 : 0.04)), lineWidth: 1)
                        }
                        for r in 0...rows {
                            let y = padT + plotH * CGFloat(r) / CGFloat(rows)
                            var line = Path()
                            line.move(to: CGPoint(x: padL, y: y))
                            line.addLine(to: CGPoint(x: padL + plotW, y: y))
                            ctx.stroke(line, with: .color(gridColor.opacity(r == rows ? 0.09 : 0.04)), lineWidth: 1)
                        }

                        // Raw stepped wheel reference
                        var stepPath = Path()
                        stepPath.move(to: CGPoint(x: padL, y: padT + plotH))
                        stepPath.addLine(to: CGPoint(x: padL, y: padT + plotH * 0.08))
                        stepPath.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH * 0.08))
                        ctx.stroke(
                            stepPath,
                            with: .color(p.muted.opacity(0.30)),
                            style: StrokeStyle(lineWidth: 1.1, dash: [4, 4])
                        )

                        // Smooth Flywheel Curve
                        let durationScale = CGFloat(max(0.30, min(1.0, config.durationMs / 700.0)))
                        let curveSpanW = plotW * (0.45 + 0.55 * durationScale)
                        let steps = 90

                        var curvePath = Path()
                        var fillPath = Path()
                        fillPath.move(to: CGPoint(x: padL, y: padT + plotH))

                        for i in 0...steps {
                            let u = Double(i) / Double(steps)
                            let yVal = evaluateCurve(u: u, curve: config.curve, durationMs: config.durationMs)
                            let px = padL + curveSpanW * CGFloat(u)
                            let py = padT + plotH - (plotH * 0.92 * CGFloat(yVal))
                            let pt = CGPoint(x: px, y: py)
                            if i == 0 { curvePath.move(to: pt) } else { curvePath.addLine(to: pt) }
                            fillPath.addLine(to: pt)
                        }

                        let settledY = padT + plotH * 0.08
                        curvePath.addLine(to: CGPoint(x: padL + plotW, y: settledY))
                        fillPath.addLine(to: CGPoint(x: padL + plotW, y: settledY))
                        fillPath.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH))
                        fillPath.closeSubpath()

                        let fillGrad = Gradient(colors: [
                            p.accent.opacity(0.20 + velNorm * 0.16),
                            p.warmAmber.opacity(0.06),
                            Color.clear
                        ])
                        ctx.fill(
                            fillPath,
                            with: .linearGradient(
                                fillGrad,
                                startPoint: CGPoint(x: padL, y: padT),
                                endPoint: CGPoint(x: padL, y: padT + plotH)
                            )
                        )

                        let strokeGrad = Gradient(colors: [p.warmAmber, p.accent])
                        let strokeShading: GraphicsContext.Shading = config.enabled
                            ? .linearGradient(strokeGrad, startPoint: CGPoint(x: padL, y: padT), endPoint: CGPoint(x: padL + plotW, y: padT))
                            : .color(p.faint)

                        ctx.stroke(
                            curvePath,
                            with: .color(p.accent.opacity(0.20 + velNorm * 0.20)),
                            style: StrokeStyle(lineWidth: 6.5, lineCap: .round, lineJoin: .round)
                        )
                        ctx.stroke(
                            curvePath,
                            with: strokeShading,
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                        )

                        // Breathing Telemetry Bead
                        let beadU = min(1.0, idlePhase * 1.15)
                        let beadYVal = evaluateCurve(u: beadU, curve: config.curve, durationMs: config.durationMs)
                        let beadX = padL + curveSpanW * CGFloat(beadU)
                        let beadY = padT + plotH - (plotH * 0.92 * CGFloat(beadYVal))

                        var dropLine = Path()
                        dropLine.move(to: CGPoint(x: beadX, y: beadY))
                        dropLine.addLine(to: CGPoint(x: beadX, y: padT + plotH))
                        ctx.stroke(dropLine, with: .color(p.accent.opacity(0.30)), lineWidth: 1)

                        let haloR: CGFloat = 8 + CGFloat(velNorm) * 10
                        let haloRect = CGRect(x: beadX - haloR, y: beadY - haloR, width: haloR * 2, height: haloR * 2)
                        ctx.fill(Path(ellipseIn: haloRect), with: .color(p.accent.opacity(0.18 + velNorm * 0.22)))

                        let dotR: CGFloat = 4.2
                        let dotRect = CGRect(x: beadX - dotR, y: beadY - dotR, width: dotR * 2, height: dotR * 2)
                        ctx.fill(Path(ellipseIn: dotRect), with: .color(.white))
                        ctx.stroke(Path(ellipseIn: dotRect), with: .color(p.accent), lineWidth: 2)
                    }
                    .frame(height: 146)

                    // Top annotations
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(config.enabled ? p.accent : p.faint)
                                .frame(width: 6.5, height: 6.5)
                            Text(config.curve.title)
                                .font(JakartaFont.semibold(11))
                                .foregroundColor(p.ink)
                        }
                        Spacer()
                        Text(liveVelocity > 1 ? String(format: "%.0f px/s", liveVelocity) : "VSync 120 Hz")
                            .font(JakartaFont.semibold(10.5))
                            .monospacedDigit()
                            .foregroundColor(liveVelocity > 1 ? p.warmAmber : p.accent)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(p.cardFillElevated)
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(p.hairline, lineWidth: 1))
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                    VStack {
                        Spacer()
                        HStack {
                            Text("0 ms")
                            Spacer()
                            Text("Raw wheel step")
                                .foregroundColor(p.faint)
                            Spacer()
                            Text(String(format: "%.0f ms", config.durationMs))
                                .foregroundColor(p.ink)
                        }
                        .font(JakartaFont.medium(10))
                        .monospacedDigit()
                        .foregroundColor(p.muted)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.wellFill))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(p.hairline, lineWidth: 1))
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                isAppActive = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                isAppActive = false
            }

            // MARK: - Clean Kin-Style Calibration Runway
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Calibration runway")
                        .font(JakartaFont.semibold(12))
                        .foregroundColor(p.ink)
                    Spacer()
                    Text("Scroll here to test feel")
                        .font(JakartaFont.regular(11))
                        .foregroundColor(p.muted)
                }

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 5) {
                        ForEach(1...24, id: \.self) { idx in
                            let isCheckpoint = (idx % 4 == 0)
                            HStack(spacing: 10) {
                                Text(String(format: "%02d", idx))
                                    .font(JakartaFont.semibold(10.5))
                                    .monospacedDigit()
                                    .foregroundColor(isCheckpoint ? p.warmAmber : p.muted)
                                    .frame(width: 24, alignment: .leading)

                                GeometryReader { barGeo in
                                    let ratio = CGFloat(0.24 + 0.56 * abs(sin(Double(idx) * 0.48)))
                                    Capsule()
                                        .fill(isCheckpoint ? p.accent.opacity(0.55) : p.muted.opacity(0.18))
                                        .frame(width: barGeo.size.width * ratio, height: 4.5)
                                        .frame(maxHeight: .infinity, alignment: .center)
                                }
                                .frame(height: 15)

                                Text(isCheckpoint ? "Glide checkpoint" : "Fluid marker")
                                    .font(JakartaFont.medium(11))
                                    .foregroundColor(isCheckpoint ? p.ink : p.muted)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5.5)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isCheckpoint ? p.cardFillElevated : p.cardFill)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(p.hairline, lineWidth: 0.75)
                            )
                        }
                    }
                    .padding(8)
                }
                .frame(height: 106)
                .background(p.wellFill)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(p.hairline, lineWidth: 1))
            }
        }
    }

    private func evaluateCurve(u: Double, curve: SmoothScrollCurve, durationMs: Double) -> Double {
        let t = max(0.0, min(1.0, u))
        switch curve {
        case .trackpadInertia:
            let k = max(3.6, min(9.0, 5.2 * (460.0 / max(140.0, durationMs))))
            let a = 24.0
            let f = { (x: Double) -> Double in
                (1.0 - exp(-k * x)) / k - (1.0 - exp(-a * x)) / a
            }
            let maxVal = max(0.0001, f(1.0))
            return max(0.0, min(1.0, f(t) / maxVal))
        case .easeOutCubic:
            let inv = 1.0 - t
            return 1.0 - inv * inv * inv
        case .easeOutQuint:
            let inv = 1.0 - t
            return 1.0 - inv * inv * inv * inv * inv
        case .springDamped:
            let k = max(4.2, min(9.5, 6.2 * (350.0 / max(140.0, durationMs))))
            let raw = 1.0 - exp(-k * t)
            let norm = 1.0 - exp(-k)
            return raw / norm
        }
    }
}
