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
        VStack(alignment: .leading, spacing: 18) {
            // MARK: - Violet Glass Hero Header
            LSPageHeader(
                title: "Scrolling",
                subtitle: "Trackpad-grade flywheel inertia synced to your display VSync.",
                metricLabel: "ENGINE",
                metricValue: state.currentScheme.scrolling.smooth.enabled ? "VSYNC 120 HZ" : "STEPPED"
            )

            // MARK: - Reference Quick Feel Preset Tiles (Picture / Video / File Style!)
            if state.currentScheme.scrolling.smooth.enabled {
                HStack(spacing: 10) {
                    ForEach(SmoothScrollPreset.allCases) { preset in
                        let active = state.currentScheme.scrolling.smooth.preset == preset
                        Button {
                            withAnimation(LSTheme.springSnappy) {
                                var scheme = state.currentScheme
                                scheme.scrolling.smooth.applyPreset(preset)
                                state.currentScheme = scheme
                            }
                        } label: {
                            VStack(spacing: 8) {
                                ColoredSquircleIcon(
                                    systemName: presetIcon(preset),
                                    tone: presetTone(preset),
                                    size: 36
                                )
                                VStack(spacing: 1.5) {
                                    Text(preset.shortTitle)
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(LSTheme.ink)
                                    Text(presetMeta(preset))
                                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                        .foregroundColor(LSTheme.muted)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(active ? Color.white : Color.white.opacity(0.68))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(
                                        active ? AnyShapeStyle(LSTheme.heroVioletGradient) : AnyShapeStyle(Color.white.opacity(0.9)),
                                        lineWidth: active ? 2 : 1.1
                                    )
                            )
                            .shadow(
                                color: active ? LSTheme.violetEnd.opacity(0.22) : LSTheme.shadowViolet,
                                radius: active ? 14 : 8,
                                x: 0,
                                y: active ? 6 : 3
                            )
                            .scaleEffect(active ? 1.02 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // MARK: - Smooth Scrolling Glass Module
            InstrumentModule(
                "Smooth Scrolling",
                caption: state.currentScheme.scrolling.smooth.preset.tagline,
                telemetryTag: state.currentScheme.scrolling.smooth.enabled ? state.currentScheme.scrolling.smooth.preset.title : "OFF"
            ) {
                InstrumentToggleRow(
                    title: "Enable smooth scrolling",
                    detail: "Smooths mouse wheel input at hardware VSync while leaving Trackpad untouched.",
                    isOn: scrollingBinding.smooth.enabled
                )

                SmoothCurveStage(
                    config: state.currentScheme.scrolling.smooth,
                    liveVelocity: state.liveScrollVelocity
                )
                .opacity(state.currentScheme.scrolling.smooth.enabled ? 1.0 : 0.45)

                if state.currentScheme.scrolling.smooth.enabled {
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
                            Text("Physics curve")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(LSTheme.ink)
                            Text("Deceleration model applied to each mouse wheel impulse.")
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
                        detail: "Smooth discrete mouse wheels only; preserve macOS native Trackpad gestures.",
                        isOn: scrollingBinding.smooth.ignoreTrackpad
                    )
                }
            }

            // MARK: - Direction & Scaling (Reference Pink Pill Segmented Control)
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
                        .font(.system(size: 13, weight: .semibold))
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

                case .byLines:
                    InstrumentToggleRow(title: "Auto distance", isOn: axisBinding.distanceAuto, disabled: disabledHoriz)
                    if !axisBinding.distanceAuto.wrappedValue {
                        CalibratedSliderRow(title: "Distance", value: axisBinding.distanceLines, range: 1...12, step: 1, unit: "lines", format: "%.0f", disabled: disabledHoriz)
                    }

                case .byPixels:
                    InstrumentToggleRow(title: "Auto distance", isOn: axisBinding.distanceAuto, disabled: disabledHoriz)
                    if !axisBinding.distanceAuto.wrappedValue {
                        CalibratedSliderRow(title: "Distance", value: axisBinding.distancePixels, range: 12...180, step: 2, unit: "px", format: "%.0f", disabled: disabledHoriz)
                    }
                }
            }

            // MARK: - Modifier Keys
            InstrumentModule(
                "Modifier Keys",
                caption: "Hold a modifier while scrolling to flip axis orientation, multiply scroll speed, or zoom."
            ) {
                ForEach(ModifierKeyType.allCases) { mod in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(mod.title)
                                .font(.system(size: 13, weight: .semibold))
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
                        }
                    }

                    if mod != ModifierKeyType.allCases.last {
                        LSHairline()
                    }
                }
            }
        }
    }

    private func presetTone(_ preset: SmoothScrollPreset) -> IconTileTone {
        switch preset {
        case .trackpad:  return .violet
        case .butter:    return .pink
        case .glide:     return .amber
        case .precision: return .cyan
        case .custom:    return .mint
        }
    }

    private func presetIcon(_ preset: SmoothScrollPreset) -> String {
        switch preset {
        case .trackpad:  return "hand.draw.fill"
        case .butter:    return "drop.fill"
        case .glide:     return "wind"
        case .precision: return "scope"
        case .custom:    return "slider.horizontal.3"
        }
    }

    private func presetMeta(_ preset: SmoothScrollPreset) -> String {
        switch preset {
        case .trackpad:  return "460 ms"
        case .butter:    return "580 ms"
        case .glide:     return "360 ms"
        case .precision: return "250 ms"
        case .custom:    return "Tuned"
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
