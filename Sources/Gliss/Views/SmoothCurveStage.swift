import SwiftUI

/// Frosted Lavender Glass Kinetic Curve Oscilloscope
/// Plots discrete wheel steps vs. the luminous Pink -> Violet -> Cyan Trackpad Inertia curve,
/// pauses cleanly when Gliss is behind another window (0% background CPU).
struct SmoothCurveStage: View {
    let config: SmoothScrollConfig
    let liveVelocity: Double

    @State private var isAppActive: Bool = NSApp.isActive

    var body: some View {
        VStack(spacing: 14) {
            // MARK: - Luminous Frosted Oscilloscope Well
            TimelineView(.animation(minimumInterval: liveVelocity > 1 ? (1.0 / 60.0) : (1.0 / 30.0), paused: !isAppActive)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let cycleDuration = max(1.4, (config.durationMs / 1000.0) * 6.5)
                let idlePhase = (t.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration
                let velNorm = min(1.0, liveVelocity / 1800.0)

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, size in
                        let padL: CGFloat = 14
                        let padR: CGFloat = 14
                        let padT: CGFloat = 26
                        let padB: CGFloat = 24
                        let plotW = max(1, size.width - padL - padR)
                        let plotH = max(1, size.height - padT - padB)

                        // 1. Soft lavender coordinate hairlines
                        let cols = 6
                        let rows = 4
                        for c in 0...cols {
                            let x = padL + plotW * CGFloat(c) / CGFloat(cols)
                            var line = Path()
                            line.move(to: CGPoint(x: x, y: padT))
                            line.addLine(to: CGPoint(x: x, y: padT + plotH))
                            ctx.stroke(line, with: .color(LSTheme.accent.opacity(c == 0 || c == cols ? 0.14 : 0.06)), lineWidth: 1)
                        }
                        for r in 0...rows {
                            let y = padT + plotH * CGFloat(r) / CGFloat(rows)
                            var line = Path()
                            line.move(to: CGPoint(x: padL, y: y))
                            line.addLine(to: CGPoint(x: padL + plotW, y: y))
                            ctx.stroke(line, with: .color(LSTheme.accent.opacity(r == rows ? 0.14 : 0.06)), lineWidth: 1)
                        }

                        // 2. Raw stepped wheel reference (subtle dashed lavender)
                        var stepPath = Path()
                        stepPath.move(to: CGPoint(x: padL, y: padT + plotH))
                        stepPath.addLine(to: CGPoint(x: padL, y: padT + plotH * 0.08))
                        stepPath.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH * 0.08))
                        ctx.stroke(
                            stepPath,
                            with: .color(LSTheme.muted.opacity(0.28)),
                            style: StrokeStyle(lineWidth: 1.2, dash: [4, 4])
                        )

                        // 3. Smooth Flywheel Inertia Curve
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

                        // Translucent lavender-pink fill beneath curve
                        let fillGrad = Gradient(colors: [
                            LSTheme.violetStart.opacity(0.26 + velNorm * 0.18),
                            LSTheme.pinkStart.opacity(0.06),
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

                        // Reference Spectrum Stroke (Pink -> Violet -> Cyan)
                        let strokeGrad = Gradient(colors: [LSTheme.pinkEnd, LSTheme.violetEnd, LSTheme.cyanEnd])
                        let strokeShading: GraphicsContext.Shading = config.enabled
                            ? .linearGradient(strokeGrad, startPoint: CGPoint(x: padL, y: padT), endPoint: CGPoint(x: padL + plotW, y: padT))
                            : .color(LSTheme.faint)

                        ctx.stroke(
                            curvePath,
                            with: .color(LSTheme.violetStart.opacity(0.26 + velNorm * 0.25)),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round)
                        )
                        ctx.stroke(
                            curvePath,
                            with: strokeShading,
                            style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round)
                        )

                        // 4. Breathing Telemetry Bead
                        let beadU = min(1.0, idlePhase * 1.15)
                        let beadYVal = evaluateCurve(u: beadU, curve: config.curve, durationMs: config.durationMs)
                        let beadX = padL + curveSpanW * CGFloat(beadU)
                        let beadY = padT + plotH - (plotH * 0.92 * CGFloat(beadYVal))

                        var dropLine = Path()
                        dropLine.move(to: CGPoint(x: beadX, y: beadY))
                        dropLine.addLine(to: CGPoint(x: beadX, y: padT + plotH))
                        ctx.stroke(dropLine, with: .color(LSTheme.violetStart.opacity(0.35)), lineWidth: 1.2)

                        let haloR: CGFloat = 8 + CGFloat(velNorm) * 10
                        let haloRect = CGRect(x: beadX - haloR, y: beadY - haloR, width: haloR * 2, height: haloR * 2)
                        ctx.fill(Path(ellipseIn: haloRect), with: .color(LSTheme.pinkEnd.opacity(0.22 + velNorm * 0.26)))

                        let dotR: CGFloat = 4.5
                        let dotRect = CGRect(x: beadX - dotR, y: beadY - dotR, width: dotR * 2, height: dotR * 2)
                        ctx.fill(Path(ellipseIn: dotRect), with: .color(.white))
                        ctx.stroke(Path(ellipseIn: dotRect), with: .color(LSTheme.violetEnd), lineWidth: 2.2)
                    }
                    .frame(height: 146)

                    // Top annotations
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(config.enabled ? LSTheme.pinkEnd : LSTheme.faint)
                                .frame(width: 7, height: 7)
                            Text(config.curve.title.uppercased())
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(LSTheme.ink)
                        }
                        Spacer()
                        Text(liveVelocity > 1 ? String(format: "%.0f px/s", liveVelocity) : "VSYNC 120 HZ")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundColor(liveVelocity > 1 ? LSTheme.pinkEnd : LSTheme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.85))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                    // Bottom axis strip
                    VStack {
                        Spacer()
                        HStack {
                            Text("0 ms")
                            Spacer()
                            Text("RAW WHEEL STEP")
                                .foregroundColor(LSTheme.faint)
                            Spacer()
                            Text(String(format: "%.0f ms", config.durationMs))
                                .foregroundColor(LSTheme.accent)
                        }
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(LSTheme.muted)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LSTheme.well)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.9), lineWidth: 1.2)
                )
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                isAppActive = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                isAppActive = false
            }

            // MARK: - Frosted Calibration Runway (Reference File-List Card Vibe)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Calibration runway")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(LSTheme.ink)
                    Spacer()
                    Text("Roll wheel inside to test glide")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(LSTheme.muted)
                }

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 6) {
                        ForEach(1...24, id: \.self) { idx in
                            let tone = runwayTone(idx)
                            HStack(spacing: 10) {
                                Text(String(format: "%02d", idx))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundColor(.white)
                                    .frame(width: 24, height: 22)
                                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(tone.gradient))

                                GeometryReader { barGeo in
                                    let ratio = CGFloat(0.25 + 0.55 * abs(sin(Double(idx) * 0.48)))
                                    Capsule()
                                        .fill(tone.glowColor.opacity(0.28))
                                        .frame(width: barGeo.size.width * ratio, height: 5)
                                        .frame(maxHeight: .infinity, alignment: .center)
                                }
                                .frame(height: 16)

                                Text(idx % 4 == 0 ? "Smooth checkpoint" : "Glide marker")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(LSTheme.muted)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.82))
                            )
                        }
                    }
                    .padding(8)
                }
                .frame(height: 108)
                .background(LSTheme.well)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.9), lineWidth: 1.2)
                )
            }
        }
    }

    private func runwayTone(_ idx: Int) -> IconTileTone {
        switch idx % 4 {
        case 0: return .pink
        case 1: return .violet
        case 2: return .amber
        default: return .cyan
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
