import SwiftUI
import AppKit

// MARK: - Accessibility Permission Banner

struct AccessibilityBanner: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        if !state.accessibilityTrusted {
            HStack(spacing: 14) {
                ColoredSquircleIcon(systemName: "hand.raised.fill", tone: .amber, size: 36)

                VStack(alignment: .leading, spacing: 2.5) {
                    Text("Accessibility permission required")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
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
                .buttonStyle(LSTactileButtonStyle(warmCTA: true))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.88))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(LSTheme.amberEnd.opacity(0.45), lineWidth: 1.2)
            )
            .shadow(color: LSTheme.amberEnd.opacity(0.15), radius: 12, x: 0, y: 5)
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
                        .font(.system(size: 18, weight: .bold, design: .rounded))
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
                VStack(spacing: 8) {
                    DevicePickerRow(
                        title: "All Devices",
                        subtitle: "Global fallback for every connected pointer",
                        icon: "display",
                        tone: .violet,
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
                                tone: dev.category == .trackpad ? .mint : .pink,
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
                                tone: .cyan,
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
        .padding(22)
        .frame(width: 480, height: 430)
        .background(LSTheme.groundTint.background(.ultraThinMaterial))
        .preferredColorScheme(.light)
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(LSTheme.faint)
            Spacer()
        }
        .padding(.top, 6)
        .padding(.horizontal, 4)
    }
}

private struct DevicePickerRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let tone: IconTileTone
    let isSelected: Bool
    let badge: String?
    let onSelect: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                ColoredSquircleIcon(systemName: icon, tone: tone, size: 34)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(LSTheme.ink)
                        if let badge {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundColor(badge == "ACTIVE" ? LSTheme.signalGreen : LSTheme.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(badge == "ACTIVE" ? LSTheme.signalGreen.opacity(0.14) : LSTheme.accentSoft))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(LSTheme.muted)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundColor(LSTheme.accent)
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isSelected ? Color.white : (hovered ? Color.white.opacity(0.88) : Color.white.opacity(0.70)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isSelected ? LSTheme.violetStart : Color.white, lineWidth: isSelected ? 1.6 : 1)
            )
            .shadow(color: LSTheme.shadowViolet, radius: 7, x: 0, y: 3)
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
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(LSTheme.ink)
                Text("Override scrolling, pointer, or buttons for a single macOS app.")
                    .font(.system(size: 11.5))
                    .foregroundColor(LSTheme.muted)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(LSTheme.accent)
                TextField("Filter applications...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundColor(LSTheme.ink)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Color.white.opacity(0.88))
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(LSTheme.lineStrong, lineWidth: 1))

            ScrollView {
                VStack(spacing: 7) {
                    Button {
                        state.selectApp(bundleID: nil, displayName: nil)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            ColoredSquircleIcon(systemName: "square.grid.2x2", tone: .violet, size: 28)
                            Text("All Apps")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(LSTheme.ink)
                            Spacer()
                            if state.selectedAppBundleID == nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(LSTheme.accent)
                            }
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.85)))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white, lineWidth: 1))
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
        .padding(22)
        .frame(width: 480, height: 480)
        .background(LSTheme.groundTint.background(.ultraThinMaterial))
        .preferredColorScheme(.light)
        .onAppear(perform: loadApps)
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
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
                    .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(app.name)
                        .font(.system(size: 13, weight: .semibold))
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
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(selected ? Color.white : Color.white.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? LSTheme.violetStart : Color.white, lineWidth: selected ? 1.5 : 1)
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
