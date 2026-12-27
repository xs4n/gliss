import SwiftUI

struct ScrollingSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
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
        let p = LiquidGlassPalette.forScheme(colorScheme)

        VStack(alignment: .leading, spacing: 18) {
            // MARK: - Kin Warm-Amber -> Glacial-Blue Hero Bento Card
            LSPageHeader(
                title: "Scrolling",
                subtitle: "Trackpad-grade flywheel inertia synced to your display VSync.",
                metricLabel: "INTERPOLATION",
                metricValue: state.currentScheme.scrolling.smooth.enabled
                    ? String(format: "%.0f ms", state.currentScheme.scrolling.smooth.durationMs)
                    : "Stepped"
            )

            // MARK: - Clean Liquid Glass Preset Bento Row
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
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    GlassIconBadge(
                                        systemName: presetIcon(preset),
                                        highlighted: active && preset != .butter,
                                        warm: active && preset == .butter,
                                        size: 30
                                    )
                                    Spacer()
                                    if active {
                                        Circle()
                                            .fill(preset == .butter ? p.warmAmber : p.accent)
                                            .frame(width: 6, height: 6)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.shortTitle)
                                        .font(JakartaFont.semibold(12.5))
                                        .foregroundColor(p.ink)
                                    Text(presetMeta(preset))
                                        .font(JakartaFont.medium(10.5))
                                        .monospacedDigit()
                                        .foregroundColor(active ? p.accent : p.muted)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .liquidGlassCard(radius: 18, elevated: active)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(active ? p.accent.opacity(0.55) : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // MARK: - Smooth Scrolling Liquid Glass Card
            InstrumentModule(
                "Smooth Scrolling",
                caption: state.currentScheme.scrolling.smooth.preset.tagline,
                telemetryTag: state.currentScheme.scrolling.smooth.enabled ? state.currentScheme.scrolling.smooth.preset.title : "Off"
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
                                .font(JakartaFont.semibold(13))
                                .foregroundColor(p.ink)
                            Text("Deceleration model applied to each mouse wheel impulse.")
                                .font(JakartaFont.regular(11.5))
                                .foregroundColor(p.muted)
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

            // MARK: - Direction & Scaling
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
                        .font(JakartaFont.semibold(13))
                        .foregroundColor(disabledHoriz ? p.faint : p.ink)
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
                                .font(JakartaFont.semibold(13))
                                .foregroundColor(p.ink)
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

    private func presetIcon(_ preset: SmoothScrollPreset) -> String {
        switch preset {
        case .trackpad:  return "hand.draw"
        case .butter:    return "drop"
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
