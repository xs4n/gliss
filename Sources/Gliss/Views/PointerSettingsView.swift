import SwiftUI

struct PointerSettingsView: View {
    @EnvironmentObject var state: AppState

    private var pointerBinding: Binding<PointerConfig> {
        Binding(
            get: { state.currentScheme.pointer },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.pointer = newVal
                scheme.pointer.enabled = true
                state.currentScheme = scheme
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            LSPageHeader(
                title: "Pointer",
                subtitle: "Calibrate raw sensor tracking and macOS acceleration curves.",
                metricLabel: "TRACKING",
                metricValue: state.currentScheme.pointer.disableAcceleration ? "1:1 LINEAR" : String(format: "%.2f ACCEL", state.currentScheme.pointer.acceleration)
            )

            // Live Pointer Curve Visualizer (Raw 1:1 Linear vs Accelerated Curve)
            InstrumentModule(
                "Response Curve",
                caption: "Press ⌃⇧⌘Z at any time to restore macOS factory pointer tracking."
            ) {
                PointerCurveCanvas(config: state.currentScheme.pointer)

                LSHairline()

                InstrumentToggleRow(
                    title: "Disable pointer acceleration",
                    detail: "Bypass macOS acceleration curve for exact 1:1 mouse movement.",
                    isOn: pointerBinding.disableAcceleration
                )

                LSHairline()

                CalibratedSliderRow(
                    title: "Pointer acceleration",
                    value: pointerBinding.acceleration,
                    range: 0.0...20.0,
                    step: 0.05,
                    format: "%.2f",
                    minLabel: "Slow",
                    maxLabel: "Fast",
                    disabled: pointerBinding.disableAcceleration.wrappedValue
                )

                CalibratedSliderRow(
                    title: "Pointer speed",
                    value: pointerBinding.speed,
                    range: 0.0...1.0,
                    step: 0.01,
                    format: "%.3f",
                    minLabel: "Slow",
                    maxLabel: "Fast",
                    disabled: pointerBinding.disableAcceleration.wrappedValue
                )

                LSHairline()

                HStack {
                    Button("Revert to system defaults") {
                        state.revertPointerToSystemDefaults()
                    }
                    .buttonStyle(LSTactileButtonStyle())
                    .keyboardShortcut("z", modifiers: [.control, .shift, .command])

                    Spacer()

                    Text("⌃⇧⌘Z")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(LSTheme.faint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(LSTheme.well)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
}

private struct PointerCurveCanvas: View {
    let config: PointerConfig

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, size in
                let pad: CGFloat = 14
                let w = max(1, size.width - pad * 2)
                let h = max(1, size.height - pad * 2)

                // Hairline grid
                for i in 0...4 {
                    let y = pad + h * CGFloat(i) / 4.0
                    var p = Path()
                    p.move(to: CGPoint(x: pad, y: y))
                    p.addLine(to: CGPoint(x: pad + w, y: y))
                    ctx.stroke(p, with: .color(.white.opacity(0.05)), lineWidth: 1)
                }

                // 1:1 linear diagonal reference
                var diag = Path()
                diag.move(to: CGPoint(x: pad, y: pad + h))
                diag.addLine(to: CGPoint(x: pad + w, y: pad))
                ctx.stroke(diag, with: .color(.white.opacity(0.14)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                // Effective pointer response curve
                var curve = Path()
                let samples = 64
                for s in 0...samples {
                    let xNorm = Double(s) / Double(samples)
                    let yNorm: Double
                    if config.disableAcceleration {
                        yNorm = xNorm
                    } else {
                        let gain = 0.55 + (config.acceleration / 20.0) * 1.1 + config.speed * 0.45
                        yNorm = min(1.0, pow(xNorm, max(0.55, 1.35 - gain * 0.32)) * min(1.3, 0.75 + gain * 0.35))
                    }
                    let pt = CGPoint(x: pad + w * CGFloat(xNorm), y: pad + h - h * CGFloat(yNorm))
                    if s == 0 { curve.move(to: pt) } else { curve.addLine(to: pt) }
                }

                ctx.stroke(curve, with: .color(LSTheme.accent.opacity(0.3)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                ctx.stroke(curve, with: .color(LSTheme.accent), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
            .frame(height: 112)

            HStack {
                Text(config.disableAcceleration ? "RAW 1:1 LINEAR" : "ACCELERATED CURVE")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(LSTheme.ink.opacity(0.8))
                Spacer()
                Text("INPUT VELOCITY → CURSOR")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundColor(LSTheme.faint)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
        }
        .background(LSTheme.well)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(LSTheme.line, lineWidth: 1)
        )
    }
}
