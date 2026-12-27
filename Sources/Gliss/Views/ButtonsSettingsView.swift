import SwiftUI

struct ButtonsSettingsView: View {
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
        VStack(alignment: .leading, spacing: 20) {
            LSPageHeader(
                title: "Buttons",
                subtitle: "Assign side buttons, filter switch bounce, and map shortcuts.",
                metricLabel: "MAPPINGS",
                metricValue: "\(state.currentScheme.buttons.mappings.count) ACTIVE"
            )

            // MARK: - Universal Back & Forward
            InstrumentModule("Side Navigation") {
                InstrumentToggleRow(
                    title: "Enable universal back and forward",
                    detail: "Translate mouse buttons 4 and 5 into universal macOS back (⌘[) and forward (⌘]) navigation.",
                    isOn: buttonsBinding.universalBackForward
                )
            }

            // MARK: - Click Debouncing
            InstrumentModule(
                "Click Debouncing",
                caption: "Suppresses worn micro-switch double-clicks inside the configured millisecond window."
            ) {
                InstrumentToggleRow(
                    title: "Debounce button clicks",
                    detail: "Ignore unintended rapid duplicate clicks.",
                    isOn: buttonsBinding.clickDebouncing.enabled
                )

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
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(LSTheme.muted)
                        HStack(spacing: 8) {
                            ForEach(MouseButtonTarget.allCases) { target in
                                let active = state.currentScheme.buttons.clickDebouncing.buttons.contains(target)
                                Button {
                                    toggleDebounceButton(target)
                                } label: {
                                    Text(shortButtonLabel(target))
                                        .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                        .foregroundColor(active ? .white : LSTheme.muted)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(active ? LSTheme.accent : LSTheme.well)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(active ? Color.white.opacity(0.18) : LSTheme.line, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }
                    }
                }
            }

            // MARK: - Button Mappings
            InstrumentModule("Button Mappings") {
                if state.currentScheme.buttons.mappings.isEmpty {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("No custom button actions yet")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(LSTheme.ink)
                            Text("Bind middle click or side buttons to Mission Control, Spaces, media keys, or shell commands.")
                                .font(.system(size: 11.5))
                                .foregroundColor(LSTheme.muted)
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
                                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                    .foregroundColor(LSTheme.accent)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(LSTheme.accentSoft)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(LSTheme.faint)

                                Text(mapping.actionDescription)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(LSTheme.ink)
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
                                        .font(.system(size: 12))
                                        .foregroundColor(LSTheme.danger.opacity(0.85))
                                        .padding(6)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(LSTheme.well)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(LSTheme.line, lineWidth: 1)
                            )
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
        }
        .sheet(item: $editingMapping) { existing in
            ButtonMappingEditSheet(mapping: existing) { saved in
                var scheme = state.currentScheme
                if let idx = scheme.buttons.mappings.firstIndex(where: { $0.id == saved.id }) {
                    scheme.buttons.mappings[idx] = saved
                    state.currentScheme = scheme
                }
            }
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

// MARK: - Button Mapping Editor Sheet

private struct ButtonMappingEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var mapping: ButtonMapping
    let onSave: (ButtonMapping) -> Void

    private var invalidLeftWithoutModifier: Bool {
        mapping.button == .left && !mapping.requireCommand && !mapping.requireOption && !mapping.requireControl && !mapping.requireShift
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Button Mapping")
                .font(.system(size: 17, weight: .bold))
                .tracking(-0.3)
                .foregroundColor(LSTheme.ink)

            InstrumentModule {
                HStack {
                    Text("Mouse button")
                        .font(.system(size: 13, weight: .medium))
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
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    modChip("⌘", isOn: $mapping.requireCommand)
                    modChip("⌥", isOn: $mapping.requireOption)
                    modChip("⌃", isOn: $mapping.requireControl)
                    modChip("⇧", isOn: $mapping.requireShift)
                }

                if invalidLeftWithoutModifier {
                    Text("Assigning an action to Left click requires at least one modifier key.")
                        .font(.system(size: 11))
                        .foregroundColor(LSTheme.danger)
                }

                LSHairline()

                HStack {
                    Text("Action")
                        .font(.system(size: 13, weight: .medium))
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
                        .padding(9)
                        .background(LSTheme.well)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(LSTheme.line, lineWidth: 1))
                }

                if mapping.action == .keyboardShortcut {
                    HStack {
                        TextField("Key (e.g. C)", text: $mapping.keyDisplay)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5, design: .monospaced))
                            .padding(8)
                            .frame(width: 110)
                            .background(LSTheme.well)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Spacer()
                        Stepper("KeyCode \(mapping.keyCode)", value: $mapping.keyCode, in: 0...127)
                            .font(.system(size: 12, design: .monospaced))
                    }
                    HStack {
                        Text("Shortcut modifiers")
                            .font(.system(size: 12))
                            .foregroundColor(LSTheme.muted)
                        Spacer()
                        modChip("⌘", isOn: $mapping.shortcutCommand)
                        modChip("⌥", isOn: $mapping.shortcutOption)
                        modChip("⌃", isOn: $mapping.shortcutControl)
                        modChip("⇧", isOn: $mapping.shortcutShift)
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
        .padding(20)
        .frame(width: 460)
        .background(LSTheme.ground)
        .preferredColorScheme(.dark)
    }

    private func modChip(_ label: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(LSTheme.springSnappy) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Text(label)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(isOn.wrappedValue ? .white : LSTheme.muted)
                .frame(width: 30, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isOn.wrappedValue ? LSTheme.accent : LSTheme.well)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isOn.wrappedValue ? Color.white.opacity(0.2) : LSTheme.line, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
