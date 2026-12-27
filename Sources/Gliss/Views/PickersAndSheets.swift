import SwiftUI
import AppKit

// MARK: - Accessibility Permission Banner

struct AccessibilityBanner: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        if !state.accessibilityTrusted {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LSTheme.warning.opacity(0.16))
                        .frame(width: 36, height: 36)
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 16))
                        .foregroundColor(LSTheme.warning)
                }

                VStack(alignment: .leading, spacing: 2.5) {
                    Text("Accessibility permission required")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(LSTheme.ink)
                    Text("Enable Gliss in System Settings > Privacy & Security > Accessibility to activate Trackpad-grade smooth scrolling.")
                        .font(.system(size: 11.5))
                        .foregroundColor(LSTheme.muted)
                }

                Spacer()

                Button("Open Settings") {
                    AccessibilityHelper.requestPermissionPrompt()
                    AccessibilityHelper.openSystemAccessibilitySettings()
                }
                .buttonStyle(LSTactileButtonStyle(prominent: true))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LSTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(LSTheme.warning.opacity(0.4), lineWidth: 1)
            )
        }
    }
}

// MARK: - Device Picker Sheet

struct DevicePickerSheet: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Select Device")
                        .font(.system(size: 17, weight: .bold))
                        .tracking(-0.3)
                        .foregroundColor(LSTheme.ink)
                    Text("Apply settings globally or calibrate a specific mouse.")
                        .font(.system(size: 11.5))
                        .foregroundColor(LSTheme.muted)
                }
                Spacer()
                Button("Refresh") {
                    DeviceManager.shared.refreshDevices()
                }
                .buttonStyle(LSTactileButtonStyle())
            }

            ScrollView {
                VStack(spacing: 6) {
                    DevicePickerRow(
                        title: "All Devices",
                        subtitle: "Global fallback for every connected pointer",
                        icon: "display",
                        isSelected: state.selectedDevice == nil,
                        badge: "GLOBAL"
                    ) {
                        state.selectDevice(nil)
                        dismiss()
                    }

                    if !state.connectedDevices.isEmpty {
                        sectionLabel("CONNECTED")
                        ForEach(state.connectedDevices) { dev in
                            DevicePickerRow(
                                title: dev.productName,
                                subtitle: dev.subtitle,
                                icon: dev.category.symbolName,
                                isSelected: state.selectedDevice == dev.matcher,
                                badge: "ACTIVE"
                            ) {
                                state.selectDevice(dev.matcher)
                                dismiss()
                            }
                        }
                    }

                    let configuredDevices = state.config.schemes.compactMap(\.matcher.device).filter { dev in
                        !state.connectedDevices.contains(where: { $0.matcher == dev })
                    }
                    if !configuredDevices.isEmpty {
                        sectionLabel("CONFIGURED (OFFLINE)")
                        ForEach(configuredDevices, id: \.self) { dev in
                            DevicePickerRow(
                                title: dev.productName,
                                subtitle: dev.category.displayName,
                                icon: dev.category.symbolName,
                                isSelected: state.selectedDevice == dev,
                                badge: "SAVED"
                            ) {
                                state.selectDevice(dev)
                                dismiss()
                            }
                        }
                    }
                }
                .padding(2)
            }
            .frame(minHeight: 240)

            LSHairline()

            HStack {
                InstrumentToggleRow(
                    title: "Auto switch to active device",
                    isOn: Binding(
                        get: { state.config.general.autoSwitchToActiveDevice },
                        set: { val in state.updateGeneral { $0.autoSwitchToActiveDevice = val } }
                    )
                )
                Spacer(minLength: 16)
                Button("Done") { dismiss() }
                    .buttonStyle(LSTactileButtonStyle(prominent: true))
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(width: 470, height: 420)
        .background(LSTheme.ground)
        .preferredColorScheme(.dark)
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(LSTheme.faint)
            Spacer()
        }
        .padding(.top, 8)
        .padding(.horizontal, 4)
    }
}

private struct DevicePickerRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let isSelected: Bool
    let badge: String?
    let onSelect: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? LSTheme.accentSoft : LSTheme.well)
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(isSelected ? LSTheme.accent : LSTheme.muted)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(LSTheme.ink)
                        if let badge {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(badge == "ACTIVE" ? LSTheme.signalGreen : LSTheme.muted)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Color.white.opacity(0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(LSTheme.muted)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(LSTheme.accent)
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? LSTheme.surfaceHover : (hovered ? LSTheme.surface : LSTheme.surface.opacity(0.6)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(isSelected ? LSTheme.accent.opacity(0.5) : LSTheme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

// MARK: - App Picker Sheet

struct AppEntry: Identifiable, Hashable {
    var id: String { bundleID }
    let bundleID: String
    let name: String
    let path: String
}

struct AppPickerSheet: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var runningApps: [AppEntry] = []
    @State private var installedApps: [AppEntry] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Configure for Application")
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                    .foregroundColor(LSTheme.ink)
                Text("Override scrolling, pointer, or buttons for a single macOS app.")
                    .font(.system(size: 11.5))
                    .foregroundColor(LSTheme.muted)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(LSTheme.faint)
                TextField("Filter applications...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundColor(LSTheme.ink)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(LSTheme.well)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(LSTheme.line, lineWidth: 1))

            ScrollView {
                VStack(spacing: 6) {
                    Button {
                        state.selectApp(bundleID: nil, displayName: nil)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.grid.2x2")
                                .font(.system(size: 15))
                                .foregroundColor(state.selectedAppBundleID == nil ? LSTheme.accent : LSTheme.muted)
                                .frame(width: 24)
                            Text("All Apps")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(LSTheme.ink)
                            Spacer()
                            if state.selectedAppBundleID == nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(LSTheme.accent)
                            }
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(LSTheme.surface))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(LSTheme.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    if !filteredRunning.isEmpty {
                        sectionHeader("RUNNING")
                        ForEach(filteredRunning) { app in appRow(app) }
                    }

                    if !filteredInstalled.isEmpty {
                        sectionHeader("INSTALLED")
                        ForEach(filteredInstalled) { app in appRow(app) }
                    }
                }
            }

            HStack {
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(LSTactileButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(width: 470, height: 470)
        .background(LSTheme.ground)
        .preferredColorScheme(.dark)
        .onAppear(perform: loadApps)
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(LSTheme.faint)
            Spacer()
        }
        .padding(.top, 6)
        .padding(.horizontal, 4)
    }

    private func appRow(_ app: AppEntry) -> some View {
        let selected = state.selectedAppBundleID == app.bundleID
        return Button {
            state.selectApp(bundleID: app.bundleID, displayName: app.name)
            dismiss()
        } label: {
            HStack(spacing: 11) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                    .resizable()
                    .frame(width: 22, height: 22)
                VStack(alignment: .leading, spacing: 1) {
                    Text(app.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(LSTheme.ink)
                    Text(app.bundleID)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(LSTheme.muted)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(LSTheme.accent)
                }
            }
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? LSTheme.surfaceHover : LSTheme.surface.opacity(0.7))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? LSTheme.accent.opacity(0.45) : LSTheme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var filteredRunning: [AppEntry] {
        guard !searchText.isEmpty else { return runningApps }
        return runningApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.bundleID.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredInstalled: [AppEntry] {
        guard !searchText.isEmpty else { return installedApps }
        return installedApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.bundleID.localizedCaseInsensitiveContains(searchText)
        }
    }

    private func loadApps() {
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> AppEntry? in
                guard let bid = app.bundleIdentifier, let url = app.bundleURL else { return nil }
                return AppEntry(bundleID: bid, name: app.localizedName ?? bid, path: url.path)
            }
        self.runningApps = Array(Set(running)).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        var found: [AppEntry] = []
        let dirs = ["/Applications", "/System/Applications"]
        let fm = FileManager.default
        for dir in dirs {
            guard let items = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for item in items where item.hasSuffix(".app") {
                let fullPath = (dir as NSString).appendingPathComponent(item)
                if let bundle = Bundle(path: fullPath), let bid = bundle.bundleIdentifier {
                    let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                        ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                        ?? item.replacingOccurrences(of: ".app", with: "")
                    found.append(AppEntry(bundleID: bid, name: name, path: fullPath))
                }
            }
        }
        let runningIDs = Set(self.runningApps.map(\.bundleID))
        self.installedApps = Array(Set(found))
            .filter { !runningIDs.contains($0.bundleID) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
