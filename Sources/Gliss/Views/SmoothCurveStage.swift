import SwiftUI

/// Signature Awwwards Instrument Component:
/// Live Kinetic Curve Oscilloscope that renders the exact mathematical smooth-scroll
/// trajectory against discrete wheel steps, breathes subtly at rest, reshapes in real time
/// as parameters change, and pulses with live wheel velocity telemetry.
struct SmoothCurveStage: View {
    let config: SmoothScrollConfig
    let liveVelocity: Double

    @State private var isAppActive: Bool = NSApp.isActive

    var body: some View {
        VStack(spacing: 12) {
            // MARK: - Live Kinetic Oscilloscope Canvas
            // Automatically pauses when Gliss is behind another app (0.0% background CPU!)
            TimelineView(.animation(minimumInterval: liveVelocity > 1 ? (1.0 / 60.0) : (1.0 / 30.0), paused: !isAppActive)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                // Idle breathing phase along the curve (one cycle ~2.8s)
                let cycleDuration = max(1.4, (config.durationMs / 1000.0) * 6.5)
                let idlePhase = (t.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration
                let velNorm = min(1.0, liveVelocity / 1800.0)

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, size in
                        let padL: CGFloat = 14
                        let padR: CGFloat = 14
                        let padT: CGFloat = 24
                        let padB: CGFloat = 22
                        let plotW = max(1, size.width - padL - padR)
                        let plotH = max(1, size.height - padT - padB)

                        // 1. Precision Swiss Coordinate Grid
                        let cols = 6
                        let rows = 4
                        for c in 0...cols {
                            let x = padL + plotW * CGFloat(c) / CGFloat(cols)
                            var line = Path()
                            line.move(to: CGPoint(x: x, y: padT))
                            line.addLine(to: CGPoint(x: x, y: padT + plotH))
                            ctx.stroke(line, with: .color(.white.opacity(c == 0 || c == cols ? 0.11 : 0.045)), lineWidth: 1)
                        }
                        for r in 0...rows {
                            let y = padT + plotH * CGFloat(r) / CGFloat(rows)
                            var line = Path()
                            line.move(to: CGPoint(x: padL, y: y))
                            line.addLine(to: CGPoint(x: padL + plotW, y: y))
                            ctx.stroke(line, with: .color(.white.opacity(r == rows ? 0.11 : 0.045)), lineWidth: 1)
                        }

                        // 2. Raw Discrete Ratchet Step Reference (faint dashed comparison)
                        var stepPath = Path()
                        stepPath.move(to: CGPoint(x: padL, y: padT + plotH))
                        stepPath.addLine(to: CGPoint(x: padL, y: padT + plotH * 0.08))
                        stepPath.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH * 0.08))
                        ctx.stroke(
                            stepPath,
                            with: .color(.white.opacity(0.16)),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                        )

                        // 3. Smooth Mathematical Curve (live reshaped by curve + duration + momentum)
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
                            if i == 0 {
                                curvePath.move(to: pt)
                            } else {
                                curvePath.addLine(to: pt)
                            }
                            fillPath.addLine(to: pt)
                        }

                        // Extend settled horizontal tail to right edge
                        let settledY = padT + plotH * 0.08
                        curvePath.addLine(to: CGPoint(x: padL + plotW, y: settledY))
                        fillPath.addLine(to: CGPoint(x: padL + plotW, y: settledY))
                        fillPath.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH))
                        fillPath.closeSubpath()

                        // Luminous gradient fill beneath curve
                        let gradient = Gradient(colors: [
                            LSTheme.accent.opacity(0.24 + velNorm * 0.22),
                            LSTheme.accent.opacity(0.02)
                        ])
                        ctx.fill(
                            fillPath,
                            with: .linearGradient(
                                gradient,
                                startPoint: CGPoint(x: padL, y: padT),
                                endPoint: CGPoint(x: padL, y: padT + plotH)
                            )
                        )

                        // Soft optical halo behind stroke
                        ctx.stroke(
                            curvePath,
                            with: .color(LSTheme.accent.opacity(0.32 + velNorm * 0.35)),
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)
                        )

                        // Primary crisp signal stroke
                        ctx.stroke(
                            curvePath,
                            with: .color(config.enabled ? LSTheme.accent : LSTheme.muted),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                        )

                        // 4. Breathing Kinetic Telemetry Bead riding the curve
                        let beadU = min(1.0, idlePhase * 1.15)
                        let beadYVal = evaluateCurve(u: beadU, curve: config.curve, durationMs: config.durationMs)
                        let beadX = padL + curveSpanW * CGFloat(beadU)
                        let beadY = padT + plotH - (plotH * 0.92 * CGFloat(beadYVal))

                        // Vertical projection hairline
                        var dropLine = Path()
                        dropLine.move(to: CGPoint(x: beadX, y: beadY))
                        dropLine.addLine(to: CGPoint(x: beadX, y: padT + plotH))
                        ctx.stroke(dropLine, with: .color(LSTheme.accent.opacity(0.35)), lineWidth: 1)

                        // Outer pulse halo (expands when real mouse wheel scrolls!)
                        let haloR: CGFloat = 7 + CGFloat(velNorm) * 10
                        let haloRect = CGRect(x: beadX - haloR, y: beadY - haloR, width: haloR * 2, height: haloR * 2)
                        ctx.fill(Path(ellipseIn: haloRect), with: .color(LSTheme.accent.opacity(0.22 + velNorm * 0.28)))

                        // Inner core dot
                        let dotR: CGFloat = 3.8
                        let dotRect = CGRect(x: beadX - dotR, y: beadY - dotR, width: dotR * 2, height: dotR * 2)
                        ctx.fill(Path(ellipseIn: dotRect), with: .color(.white))
                        ctx.stroke(Path(ellipseIn: dotRect), with: .color(LSTheme.accent), lineWidth: 1.8)
                    }
                    .frame(height: 146)

                    // Top-left & Top-right corner optical annotations (Awwwards corner discipline)
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(config.enabled ? LSTheme.accent : LSTheme.faint)
                                .frame(width: 6, height: 6)
                            Text(config.curve.title.uppercased())
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(LSTheme.ink.opacity(0.85))
                        }
                        Spacer()
                        Text(liveVelocity > 1 ? String(format: "%.0f px/s", liveVelocity) : "120 HZ INTERPOLATOR")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundColor(liveVelocity > 1 ? LSTheme.accent : LSTheme.muted)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 7)

                    // Bottom coordinate strip
                    VStack {
                        Spacer()
                        HStack {
                            Text("0 ms")
                            Spacer()
                            Text("RAW STEP")
                                .foregroundColor(LSTheme.faint)
                            Spacer()
                            Text(String(format: "%.0f ms", config.durationMs))
                                .foregroundColor(LSTheme.ink.opacity(0.75))
                        }
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(LSTheme.faint)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LSTheme.well)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(LSTheme.line, lineWidth: 1)
                )
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                isAppActive = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                isAppActive = false
            }

            // MARK: - Live Smooth Scroll Test Runway
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Calibration runway")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(LSTheme.muted)
                    Spacer()
                    Text("Roll wheel inside to test feel")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(LSTheme.faint)
                }

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 4) {
                        ForEach(1...28, id: \.self) { idx in
                            HStack(spacing: 10) {
                                Text(String(format: "%02d", idx))
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundColor(idx % 4 == 0 ? LSTheme.accent : LSTheme.faint)
                                    .frame(width: 24, alignment: .leading)

                                GeometryReader { barGeo in
                                    let ratio = CGFloat(0.22 + 0.55 * abs(sin(Double(idx) * 0.45)))
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .fill(idx % 4 == 0 ? LSTheme.accent.opacity(0.65) : Color.white.opacity(0.1))
                                        .frame(width: barGeo.size.width * ratio, height: 4)
                                        .frame(maxHeight: .infinity, alignment: .center)
                                }
                                .frame(height: 14)

                                Text(idx % 4 == 0 ? "Checkpoint" : "Glide marker")
                                    .font(.system(size: 10.5))
                                    .foregroundColor(LSTheme.muted)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(idx % 4 == 0 ? LSTheme.accentSoft.opacity(0.5) : Color.white.opacity(0.02))
                            )
                        }
                    }
                    .padding(8)
                }
                .frame(height: 104)
                .background(LSTheme.well)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(LSTheme.line, lineWidth: 1)
                )
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                isAppActive = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                isAppActive = false
            }
        }
    }

    private func evaluateCurve(u: Double, curve: SmoothScrollCurve, durationMs: Double) -> Double {
        let t = max(0.0, min(1.0, u))
        switch curve {
        case .trackpadInertia:
            // Analytical integral of soft-attack + viscous exponential flywheel (matches Apple Trackpad glide!)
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
