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
        VStack(alignment: .leading, spacing: 18) {
            LSPageHeader(
                title: "Pointer",
                subtitle: "Calibrate raw sensor tracking and macOS acceleration curves.",
                metricLabel: "TRACKING",
                metricValue: state.currentScheme.pointer.disableAcceleration ? "1:1 LINEAR" : String(format: "%.2f ACCEL", state.currentScheme.pointer.acceleration)
            )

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
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(LSTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(LSTheme.well)
                        .clipShape(Capsule())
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

                for i in 0...4 {
                    let y = pad + h * CGFloat(i) / 4.0
                    var p = Path()
                    p.move(to: CGPoint(x: pad, y: y))
                    p.addLine(to: CGPoint(x: pad + w, y: y))
                    ctx.stroke(p, with: .color(LSTheme.accent.opacity(0.08)), lineWidth: 1)
                }

                var diag = Path()
                diag.move(to: CGPoint(x: pad, y: pad + h))
                diag.addLine(to: CGPoint(x: pad + w, y: pad))
                ctx.stroke(diag, with: .color(LSTheme.muted.opacity(0.26)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))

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

                let strokeGrad = Gradient(colors: [LSTheme.pinkEnd, LSTheme.violetEnd, LSTheme.cyanEnd])
                ctx.stroke(curve, with: .color(LSTheme.violetStart.opacity(0.25)), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                ctx.stroke(
                    curve,
                    with: .linearGradient(strokeGrad, startPoint: CGPoint(x: pad, y: pad + h), endPoint: CGPoint(x: pad + w, y: pad)),
                    style: StrokeStyle(lineWidth: 2.8, lineCap: .round)
                )
            }
            .frame(height: 118)

            HStack {
                Text(config.disableAcceleration ? "RAW 1:1 LINEAR" : "ACCELERATED CURVE")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(LSTheme.ink)
                Spacer()
                Text("INPUT VELOCITY → CURSOR")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(LSTheme.muted)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
        }
        .background(LSTheme.well)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.9), lineWidth: 1.2)
        )
    }
}
