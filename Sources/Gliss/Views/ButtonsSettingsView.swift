import SwiftUI

struct ButtonsSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var state: AppState
    @State private var editingMapping: ButtonMapping? = nil
    @State private var showAddSheet = false

    private var buttonsBinding: Binding<ButtonsConfig> {
        Binding(
            get: { state.currentScheme.buttons },
            set: { newVal in
                var scheme = state.currentScheme
                scheme.buttons = newVal
                state.currentScheme = scheme
            }
        )
    }

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            LSPageHeader(
                title: "Buttons",
                subtitle: "Assign side buttons, filter switch bounce, and map shortcuts.",
                metricLabel: "MAPPINGS",
                metricValue: "\(state.currentScheme.buttons.mappings.count) Active"
            )

            InstrumentModule("Side Navigation") {
                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "arrow.left.arrow.right", highlighted: true, size: 32)
                    InstrumentToggleRow(
                        title: "Enable universal back and forward",
                        detail: "Translate mouse buttons 4 and 5 into universal macOS back (⌘[) and forward (⌘]).",
                        isOn: buttonsBinding.universalBackForward
                    )
                }
            }

            InstrumentModule(
                "Click Debouncing",
                caption: "Suppresses worn micro-switch double-clicks inside the configured millisecond window."
            ) {
                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "timer", warm: true, size: 32)
                    InstrumentToggleRow(
                        title: "Debounce button clicks",
                        detail: "Ignore unintended rapid duplicate clicks.",
                        isOn: buttonsBinding.clickDebouncing.enabled
                    )
                }

                if buttonsBinding.clickDebouncing.wrappedValue.enabled {
                    LSHairline()

                    CalibratedSliderRow(
                        title: "Debounce window",
                        value: buttonsBinding.clickDebouncing.timeoutMs,
                        range: 10...250,
                        step: 5,
                        unit: "ms",
                        format: "%.0f",
                        minLabel: "10 ms",
                        maxLabel: "250 ms"
                    )

                    InstrumentToggleRow(
                        title: "Reset timer on mouse up",
                        detail: "Start the debounce window when the button is released instead of pressed.",
                        isOn: buttonsBinding.clickDebouncing.resetTimerOnMouseUp
                    )

                    LSHairline()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Protected buttons")
                            .font(JakartaFont.semibold(12))
                            .foregroundColor(p.muted)
                        HStack(spacing: 8) {
                            ForEach(MouseButtonTarget.allCases) { target in
                                let active = state.currentScheme.buttons.clickDebouncing.buttons.contains(target)
                                Button {
                                    toggleDebounceButton(target)
                                } label: {
                                    Text(shortButtonLabel(target))
                                        .font(active ? JakartaFont.semibold(11.5) : JakartaFont.medium(11.5))
                                        .foregroundColor(active ? .white : p.muted)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule()
                                                .fill(active ? AnyShapeStyle(p.primaryPillGradient) : AnyShapeStyle(p.wellFill))
                                        )
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(active ? Color.white.opacity(0.3) : p.hairline, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }
                    }
                }
            }

            InstrumentModule("Button Mappings") {
                if state.currentScheme.buttons.mappings.isEmpty {
                    HStack(spacing: 12) {
                        GlassIconBadge(systemName: "command", highlighted: true, size: 34)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("No custom button actions yet")
                                .font(JakartaFont.semibold(13.5))
                                .foregroundColor(p.ink)
                            Text("Bind middle click or side buttons to Mission Control, Spaces, media keys, or shell commands.")
                                .font(JakartaFont.regular(11.5))
                                .foregroundColor(p.muted)
                        }
                        Spacer()
                        Button {
                            showAddSheet = true
                        } label: {
                            Label("Add Mapping", systemImage: "plus")
                        }
                        .buttonStyle(LSTactileButtonStyle(prominent: true))
                    }
                } else {
                    VStack(spacing: 10) {
                        ForEach(state.currentScheme.buttons.mappings) { mapping in
                            HStack(spacing: 12) {
                                Text(mapping.triggerDescription)
                                    .font(JakartaFont.semibold(11.5))
                                    .foregroundColor(p.accent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(p.accentSoft))

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(p.faint)

                                Text(mapping.actionDescription)
                                    .font(JakartaFont.semibold(12.5))
                                    .foregroundColor(p.ink)
                                    .lineLimit(1)

                                Spacer()

                                Button("Edit") {
                                    editingMapping = mapping
                                }
                                .buttonStyle(LSGhostButtonStyle())

                                Button {
                                    deleteMapping(mapping.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(p.danger)
                                        .padding(6)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(p.wellFill)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(p.hairline, lineWidth: 1))
                        }
                    }

                    HStack {
                        Spacer()
                        Button {
                            showAddSheet = true
                        } label: {
                            Label("Add Mapping", systemImage: "plus")
                        }
                        .buttonStyle(LSTactileButtonStyle(prominent: true))
                    }
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            ButtonMappingEditSheet(mapping: ButtonMapping()) { saved in
                var scheme = state.currentScheme
                scheme.buttons.mappings.append(saved)
                state.currentScheme = scheme
            }
            .preferredColorScheme(colorScheme)
        }
        .sheet(item: $editingMapping) { existing in
            ButtonMappingEditSheet(mapping: existing) { saved in
                var scheme = state.currentScheme
                if let idx = scheme.buttons.mappings.firstIndex(where: { $0.id == saved.id }) {
                    scheme.buttons.mappings[idx] = saved
                    state.currentScheme = scheme
                }
            }
            .preferredColorScheme(colorScheme)
        }
    }

    private func shortButtonLabel(_ target: MouseButtonTarget) -> String {
        switch target {
        case .left: return "Left"
        case .right: return "Right"
        case .middle: return "Middle"
        case .back: return "Back"
        case .forward: return "Forward"
        }
    }

    private func toggleDebounceButton(_ target: MouseButtonTarget) {
        withAnimation(LSTheme.springSnappy) {
            var scheme = state.currentScheme
            if let idx = scheme.buttons.clickDebouncing.buttons.firstIndex(of: target) {
                scheme.buttons.clickDebouncing.buttons.remove(at: idx)
            } else {
                scheme.buttons.clickDebouncing.buttons.append(target)
            }
            state.currentScheme = scheme
        }
    }

    private func deleteMapping(_ id: UUID) {
        withAnimation(LSTheme.springSnappy) {
            var scheme = state.currentScheme
            scheme.buttons.mappings.removeAll { $0.id == id }
            state.currentScheme = scheme
        }
    }
}

private struct ButtonMappingEditSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @State var mapping: ButtonMapping
    let onSave: (ButtonMapping) -> Void

    private var invalidLeftWithoutModifier: Bool {
        mapping.button == .left && !mapping.requireCommand && !mapping.requireOption && !mapping.requireControl && !mapping.requireShift
    }

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 16) {
            Text("Button Mapping")
                .font(JakartaFont.bold(18))
                .foregroundColor(p.ink)

            InstrumentModule {
                HStack {
                    Text("Mouse button")
                        .font(JakartaFont.semibold(13))
                    Spacer()
                    Picker("", selection: $mapping.button) {
                        ForEach(MouseButtonTarget.allCases) { target in
                            Text(target.title).tag(target)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 190)
                }

                LSHairline()

                HStack {
                    Text("Required modifiers")
                        .font(JakartaFont.semibold(13))
                    Spacer()
                    modChip("⌘", isOn: $mapping.requireCommand, p: p)
                    modChip("⌥", isOn: $mapping.requireOption, p: p)
                    modChip("⌃", isOn: $mapping.requireControl, p: p)
                    modChip("⇧", isOn: $mapping.requireShift, p: p)
                }

                if invalidLeftWithoutModifier {
                    Text("Assigning an action to Left click requires at least one modifier key.")
                        .font(JakartaFont.regular(11))
                        .foregroundColor(p.danger)
                }

                LSHairline()

                HStack {
                    Text("Action")
                        .font(JakartaFont.semibold(13))
                    Spacer()
                    Picker("", selection: $mapping.action) {
                        ForEach(ButtonActionKind.allCases) { act in
                            Text(act.title).tag(act)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 190)
                }

                if mapping.action == .runCommand {
                    TextField("Shell command (e.g. open -a Safari)", text: $mapping.shellCommand)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5, design: .monospaced))
                        .padding(10)
                        .background(p.wellFill)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                if mapping.action == .keyboardShortcut {
                    HStack {
                        TextField("Key (e.g. C)", text: $mapping.keyDisplay)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5, design: .monospaced))
                            .padding(8)
                            .frame(width: 110)
                            .background(p.wellFill)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        Spacer()
                        Stepper("KeyCode \(mapping.keyCode)", value: $mapping.keyCode, in: 0...127)
                            .font(JakartaFont.medium(12))
                    }
                    HStack {
                        Text("Shortcut modifiers")
                            .font(JakartaFont.medium(12))
                            .foregroundColor(p.muted)
                        Spacer()
                        modChip("⌘", isOn: $mapping.shortcutCommand, p: p)
                        modChip("⌥", isOn: $mapping.shortcutOption, p: p)
                        modChip("⌃", isOn: $mapping.shortcutControl, p: p)
                        modChip("⇧", isOn: $mapping.shortcutShift, p: p)
                    }
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(LSTactileButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button("Save Mapping") {
                    onSave(mapping)
                    dismiss()
                }
                .buttonStyle(LSTactileButtonStyle(prominent: true))
                .disabled(invalidLeftWithoutModifier)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 470)
        .background(p.canvasTint.background(.ultraThinMaterial))
    }

    private func modChip(_ label: String, isOn: Binding<Bool>, p: LiquidGlassPalette) -> some View {
        Button {
            withAnimation(LSTheme.springSnappy) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Text(label)
                .font(JakartaFont.bold(12.5))
                .foregroundColor(isOn.wrappedValue ? .white : p.muted)
                .frame(width: 32, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isOn.wrappedValue ? AnyShapeStyle(p.primaryPillGradient) : AnyShapeStyle(p.wellFill))
                )
        }
        .buttonStyle(.plain)
    }
}
