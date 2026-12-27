import SwiftUI
import AppKit

// MARK: - Accessibility Permission Banner

struct AccessibilityBanner: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var state: AppState

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        if !state.accessibilityTrusted {
            HStack(spacing: 14) {
                GlassIconBadge(systemName: "hand.raised", warm: true, size: 36)

                VStack(alignment: .leading, spacing: 2.5) {
                    Text("Accessibility permission required")
                        .font(JakartaFont.bold(13.5))
                        .foregroundColor(p.ink)
                    Text("Enable Gliss in System Settings > Privacy & Security > Accessibility to activate Trackpad-grade smooth scrolling.")
                        .font(JakartaFont.regular(11.5))
                        .foregroundColor(p.muted)
                }

                Spacer()

                Button("Open Settings") {
                    AccessibilityHelper.requestPermissionPrompt()
                    AccessibilityHelper.openSystemAccessibilitySettings()
                }
                .buttonStyle(LSTactileButtonStyle(prominent: true))
            }
            .padding(14)
            .liquidGlassCard(radius: 18, elevated: true)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(p.warmAmber.opacity(0.45), lineWidth: 1.2)
            )
        }
    }
}

// MARK: - Device Picker Sheet

struct DevicePickerSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Select Device")
                        .font(JakartaFont.bold(18))
                        .foregroundColor(p.ink)
                    Text("Apply settings globally or calibrate a specific mouse.")
                        .font(JakartaFont.regular(11.5))
                        .foregroundColor(p.muted)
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
                        isSelected: state.selectedDevice == nil,
                        badge: "Global"
                    ) {
                        state.selectDevice(nil)
                        dismiss()
                    }

                    if !state.connectedDevices.isEmpty {
                        sectionLabel("Connected", p: p)
                        ForEach(state.connectedDevices) { dev in
                            DevicePickerRow(
                                title: dev.productName,
                                subtitle: dev.subtitle,
                                icon: dev.category.symbolName,
                                isSelected: state.selectedDevice == dev.matcher,
                                badge: "Active"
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
                        sectionLabel("Configured (Offline)", p: p)
                        ForEach(configuredDevices, id: \.self) { dev in
                            DevicePickerRow(
                                title: dev.productName,
                                subtitle: dev.category.displayName,
                                icon: dev.category.symbolName,
                                isSelected: state.selectedDevice == dev,
                                badge: "Saved"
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
        .background(p.canvasTint.background(.ultraThinMaterial))
    }

    private func sectionLabel(_ text: String, p: LiquidGlassPalette) -> some View {
        HStack {
            Text(text)
                .font(JakartaFont.semibold(11))
                .foregroundColor(p.faint)
            Spacer()
        }
        .padding(.top, 6)
        .padding(.horizontal, 4)
    }
}

private struct DevicePickerRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let subtitle: String
    let icon: String
    let isSelected: Bool
    let badge: String?
    let onSelect: () -> Void

    @State private var hovered = false

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        Button(action: onSelect) {
            HStack(spacing: 12) {
                GlassIconBadge(systemName: icon, highlighted: isSelected, size: 34)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(JakartaFont.semibold(13.5))
                            .foregroundColor(p.ink)
                        if let badge {
                            Text(badge)
                                .font(JakartaFont.semibold(10))
                                .foregroundColor(badge == "Active" ? p.emerald : p.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(badge == "Active" ? p.emerald.opacity(0.14) : p.accentSoft))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(p.muted)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundColor(p.accent)
                }
            }
            .padding(11)
            .liquidGlassCard(radius: 15, elevated: isSelected || hovered)
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(isSelected ? p.accent.opacity(0.55) : Color.clear, lineWidth: 1.4)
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
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var runningApps: [AppEntry] = []
    @State private var installedApps: [AppEntry] = []

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Configure for Application")
                    .font(JakartaFont.bold(18))
                    .foregroundColor(p.ink)
                Text("Override scrolling, pointer, or buttons for a single macOS app.")
                    .font(JakartaFont.regular(11.5))
                    .foregroundColor(p.muted)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(p.muted)
                TextField("Filter applications...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(JakartaFont.regular(13))
                    .foregroundColor(p.ink)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(p.wellFill)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(p.hairline, lineWidth: 1))

            ScrollView {
                VStack(spacing: 7) {
                    Button {
                        state.selectApp(bundleID: nil, displayName: nil)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            GlassIconBadge(systemName: "square.grid.2x2", highlighted: state.selectedAppBundleID == nil, size: 28)
                            Text("All Apps")
                                .font(JakartaFont.semibold(13.5))
                                .foregroundColor(p.ink)
                            Spacer()
                            if state.selectedAppBundleID == nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(p.accent)
                            }
                        }
                        .padding(10)
                        .liquidGlassCard(radius: 14, elevated: state.selectedAppBundleID == nil)
                    }
                    .buttonStyle(.plain)

                    if !filteredRunning.isEmpty {
                        sectionHeader("Running", p: p)
                        ForEach(filteredRunning) { app in appRow(app, p: p) }
                    }

                    if !filteredInstalled.isEmpty {
                        sectionHeader("Installed", p: p)
                        ForEach(filteredInstalled) { app in appRow(app, p: p) }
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
        .background(p.canvasTint.background(.ultraThinMaterial))
        .onAppear(perform: loadApps)
    }

    private func sectionHeader(_ title: String, p: LiquidGlassPalette) -> some View {
        HStack {
            Text(title)
                .font(JakartaFont.semibold(11))
                .foregroundColor(p.faint)
            Spacer()
        }
        .padding(.top, 6)
        .padding(.horizontal, 4)
    }

    private func appRow(_ app: AppEntry, p: LiquidGlassPalette) -> some View {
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
                        .font(JakartaFont.semibold(13))
                        .foregroundColor(p.ink)
                    Text(app.bundleID)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(p.muted)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(p.accent)
                }
            }
            .padding(10)
            .liquidGlassCard(radius: 14, elevated: selected)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? p.accent.opacity(0.55) : Color.clear, lineWidth: 1.4)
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
