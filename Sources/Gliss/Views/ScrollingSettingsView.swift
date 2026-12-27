import SwiftUI

struct ScrollingSettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var selectedAxis: ScrollAxis = .vertical

    private var scrollingBinding: Binding<ScrollingConfig> {
        Binding(
            get: { state.currentScheme.scrolling },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.scrolling = newVal
                state.currentScheme = scheme
            }
        )
    }

    private var axisBinding: Binding<DirectionalScrollConfig> {
        Binding(
            get: {
                selectedAxis == .vertical
                    ? state.currentScheme.scrolling.vertical
                    : state.currentScheme.scrolling.horizontal
            },
            set: { newVal in
                var scheme = state.currentScheme
                if selectedAxis == .vertical {
                    scheme.scrolling.vertical = newVal
                } else {
                    scheme.scrolling.horizontal = newVal
                }
                state.currentScheme = scheme
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // MARK: - Editorial Header + Axis Selector
            LSPageHeader(
                title: "Scrolling",
                subtitle: "Shape wheel inertia, direction, acceleration curves, and modifier keys.",
                metricLabel: "INTERPOLATION",
                metricValue: state.currentScheme.scrolling.smooth.enabled ? "120 HZ" : "STEPPED"
            )

            // MARK: - Signature Smooth Scrolling Instrument Module
            InstrumentModule(
                "Smooth Scrolling",
                caption: "Converts discrete wheel detents into continuous pixel motion with sub-pixel remainder preservation.",
                telemetryTag: state.currentScheme.scrolling.smooth.enabled ? "ACTIVE" : "BYPASSED"
            ) {
                InstrumentToggleRow(
                    title: "Enable smooth scrolling",
                    detail: "Smooths mouse wheel input at 120Hz while leaving native trackpad gestures untouched.",
                    isOn: scrollingBinding.smooth.enabled
                )

                // Always show the live Kinetic Curve Oscilloscope so the instrument stays alive & legible
                SmoothCurveStage(
                    config: state.currentScheme.scrolling.smooth,
                    liveVelocity: state.liveScrollVelocity
                )
                .opacity(state.currentScheme.scrolling.smooth.enabled ? 1.0 : 0.45)

                if state.currentScheme.scrolling.smooth.enabled {
                    LSHairline()

                    // Preset Pill Strip (Trackpad-feel presets)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Feel preset")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(LSTheme.muted)
                            Spacer()
                            Text(state.currentScheme.scrolling.smooth.preset.title)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(LSTheme.accent)
                        }

                        HStack(spacing: 6) {
                            ForEach(SmoothScrollPreset.allCases) { preset in
                                let active = state.currentScheme.scrolling.smooth.preset == preset
                                Button {
                                    withAnimation(LSTheme.springSnappy) {
                                        var scheme = state.currentScheme
                                        scheme.scrolling.smooth.applyPreset(preset)
                                        state.currentScheme = scheme
                                    }
                                } label: {
                                    Text(preset.shortTitle)
                                        .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                        .foregroundColor(active ? .white : LSTheme.muted)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(active ? LSTheme.accent : LSTheme.well)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(active ? Color.white.opacity(0.2) : LSTheme.line, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }

                        Text(state.currentScheme.scrolling.smooth.preset.tagline)
                            .font(.system(size: 11.5))
                            .foregroundColor(LSTheme.muted)
                    }

                    LSHairline()

                    CalibratedSliderRow(
                        title: "Coast duration",
                        value: smoothCustomBinding(\.durationMs),
                        range: 140...700,
                        step: 10,
                        unit: "ms",
                        format: "%.0f",
                        minLabel: "140 ms crisp",
                        maxLabel: "700 ms liquid"
                    )

                    CalibratedSliderRow(
                        title: "Step distance",
                        value: smoothCustomBinding(\.stepSize),
                        range: 16...120,
                        step: 2,
                        unit: "px",
                        format: "%.0f",
                        minLabel: "16 px",
                        maxLabel: "120 px"
                    )

                    CalibratedSliderRow(
                        title: "Flick momentum",
                        value: smoothCustomBinding(\.momentumGain),
                        range: 1.0...5.0,
                        step: 0.1,
                        unit: "×",
                        format: "%.1f",
                        minLabel: "1.0× linear",
                        maxLabel: "5.0× effortless"
                    )

                    LSHairline()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Easing curve")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(LSTheme.ink)
                            Text("Mathematical deceleration profile applied per wheel impulse.")
                                .font(.system(size: 11))
                                .foregroundColor(LSTheme.muted)
                        }
                        Spacer()
                        Picker("", selection: smoothCustomBinding(\.curve)) {
                            ForEach(SmoothScrollCurve.allCases) { curve in
                                Text(curve.title).tag(curve)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 175)
                    }

                    LSHairline()

                    InstrumentToggleRow(
                        title: "Ignore trackpad",
                        detail: "Only smooth discrete mouse wheels; preserve macOS native trackpad inertia.",
                        isOn: scrollingBinding.smooth.ignoreTrackpad
                    )
                }
            }

            // MARK: - Axis Orientation & Classic LinearMouse Scroll Mode
            HStack {
                LSSegmentedControl(
                    items: ScrollAxis.allCases,
                    selection: $selectedAxis,
                    title: { $0.title }
                )
                Spacer()
            }

            let disabledHoriz = (selectedAxis == .horizontal && state.currentScheme.scrolling.copyHorizontalFromVertical)

            InstrumentModule("Direction & Scaling") {
                if selectedAxis == .horizontal {
                    InstrumentToggleRow(
                        title: "Copy settings from vertical",
                        detail: "Mirror vertical reverse and scaling parameters on the horizontal axis.",
                        isOn: scrollingBinding.copyHorizontalFromVertical
                    )
                    LSHairline()
                }

                InstrumentToggleRow(
                    title: "Reverse scrolling",
                    detail: selectedAxis == .horizontal
                        ? "Invert left and right wheel direction."
                        : "Invert natural scroll direction for traditional mouse wheels.",
                    isOn: axisBinding.reverse,
                    disabled: disabledHoriz
                )

                LSHairline()

                HStack {
                    Text("Scrolling mode")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(disabledHoriz ? LSTheme.faint : LSTheme.ink)
                    Spacer()
                    Picker("", selection: axisBinding.mode) {
                        ForEach(ScrollingMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 170)
                    .disabled(disabledHoriz)
                }

                switch axisBinding.mode.wrappedValue {
                case .accelerated:
                    CalibratedSliderRow(
                        title: "Scrolling acceleration",
                        value: axisBinding.acceleration,
                        range: 0.0...10.0,
                        step: 0.05,
                        format: "%.2f",
                        minLabel: "0.00",
                        maxLabel: "10.00",
                        disabled: disabledHoriz
                    )

                    CalibratedSliderRow(
                        title: "Scrolling speed",
                        value: axisBinding.speed,
                        range: 0.0...128.0,
                        step: 1.0,
                        format: "%.0f",
                        minLabel: "0",
                        maxLabel: "128",
                        disabled: disabledHoriz
                    )

                    if axisBinding.acceleration.wrappedValue == 0 && axisBinding.speed.wrappedValue == 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(LSTheme.warning)
                            Text("Scrolling is disabled based on the current settings.")
                                .font(.system(size: 11.5))
                                .foregroundColor(LSTheme.warning)
                        }
                    }

                case .byLines:
                    InstrumentToggleRow(
                        title: "Auto distance",
                        isOn: axisBinding.distanceAuto,
                        disabled: disabledHoriz
                    )
                    if !axisBinding.distanceAuto.wrappedValue {
                        CalibratedSliderRow(
                            title: "Distance",
                            value: axisBinding.distanceLines,
                            range: 1...12,
                            step: 1,
                            unit: "lines",
                            format: "%.0f",
                            disabled: disabledHoriz
                        )
                    }

                case .byPixels:
                    InstrumentToggleRow(
                        title: "Auto distance",
                        isOn: axisBinding.distanceAuto,
                        disabled: disabledHoriz
                    )
                    if !axisBinding.distanceAuto.wrappedValue {
                        CalibratedSliderRow(
                            title: "Distance",
                            value: axisBinding.distancePixels,
                            range: 12...180,
                            step: 2,
                            unit: "px",
                            format: "%.0f",
                            disabled: disabledHoriz
                        )
                    }
                }
            }

            // MARK: - Modifier Keys
            InstrumentModule(
                "Modifier Keys",
                caption: "Hold a key while scrolling to flip axis orientation, multiply scroll speed, or zoom."
            ) {
                ForEach(ModifierKeyType.allCases) { mod in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(mod.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(LSTheme.ink)
                            Spacer()
                            Picker("", selection: modifierKindBinding(for: mod)) {
                                ForEach(ModifierActionKind.allCases) { kind in
                                    Text(kind.title).tag(kind)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 180)
                        }

                        if state.currentScheme.scrolling.modifiers[mod].kind == .changeSpeed {
                            CalibratedSliderRow(
                                title: "Speed scale",
                                value: modifierScaleBinding(for: mod),
                                range: 0.2...6.0,
                                step: 0.1,
                                unit: "×",
                                format: "%.1f"
                            )
                            .padding(.top, 2)
                        }
                    }

                    if mod != ModifierKeyType.allCases.last {
                        LSHairline()
                    }
                }
            }
        }
    }

    private func smoothCustomBinding<T>(_ keyPath: WritableKeyPath<SmoothScrollConfig, T>) -> Binding<T> {
        Binding(
            get: { state.currentScheme.scrolling.smooth[keyPath: keyPath] },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.scrolling.smooth[keyPath: keyPath] = newVal
                scheme.scrolling.smooth.preset = .custom
                state.currentScheme = scheme
            }
        )
    }

    private func modifierKindBinding(for mod: ModifierKeyType) -> Binding<ModifierActionKind> {
        Binding(
            get: { state.currentScheme.scrolling.modifiers[mod].kind },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.scrolling.modifiers[mod].kind = newVal
                state.currentScheme = scheme
            }
        )
    }

    private func modifierScaleBinding(for mod: ModifierKeyType) -> Binding<Double> {
        Binding(
            get: { state.currentScheme.scrolling.modifiers[mod].speedScale },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.scrolling.modifiers[mod].speedScale = newVal
                state.currentScheme = scheme
            }
        )
    }
}
