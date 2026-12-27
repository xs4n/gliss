import SwiftUI

struct PointerSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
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
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            LSPageHeader(
                title: "Pointer",
                subtitle: "Calibrate raw sensor tracking and macOS acceleration curves.",
                metricLabel: "TRACKING",
                metricValue: state.currentScheme.pointer.disableAcceleration ? "1:1 Linear" : String(format: "%.2f accel", state.currentScheme.pointer.acceleration)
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
                        .font(JakartaFont.semibold(11))
                        .foregroundColor(p.muted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(p.wellFill)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(p.hairline, lineWidth: 1))
                }
            }
        }
    }
}

private struct PointerCurveCanvas: View {
    @Environment(\.colorScheme) private var colorScheme
    let config: PointerConfig

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        ZStack(alignment: .topLeading) {
            Canvas { ctx, size in
                let pad: CGFloat = 14
                let w = max(1, size.width - pad * 2)
                let h = max(1, size.height - pad * 2)

                let gridColor = p.isDark ? Color.white : Color.black
                for i in 0...4 {
                    let y = pad + h * CGFloat(i) / 4.0
                    var line = Path()
                    line.move(to: CGPoint(x: pad, y: y))
                    line.addLine(to: CGPoint(x: pad + w, y: y))
                    ctx.stroke(line, with: .color(gridColor.opacity(0.05)), lineWidth: 1)
                }

                var diag = Path()
                diag.move(to: CGPoint(x: pad, y: pad + h))
                diag.addLine(to: CGPoint(x: pad + w, y: pad))
                ctx.stroke(diag, with: .color(p.muted.opacity(0.28)), style: StrokeStyle(lineWidth: 1.1, dash: [4, 4]))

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

                let strokeGrad = Gradient(colors: [p.warmAmber, p.accent])
                ctx.stroke(curve, with: .color(p.accent.opacity(0.22)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                ctx.stroke(
                    curve,
                    with: .linearGradient(strokeGrad, startPoint: CGPoint(x: pad, y: pad + h), endPoint: CGPoint(x: pad + w, y: pad)),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                )
            }
            .frame(height: 118)

            HStack {
                Text(config.disableAcceleration ? "Raw 1:1 Linear" : "Accelerated Curve")
                    .font(JakartaFont.semibold(11))
                    .foregroundColor(p.ink)
                Spacer()
                Text("Input → Cursor")
                    .font(JakartaFont.medium(10.5))
                    .foregroundColor(p.muted)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
        }
        .background(p.wellFill)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(p.hairline, lineWidth: 1))
    }
}
