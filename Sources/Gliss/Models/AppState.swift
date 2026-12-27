import Foundation
import SwiftUI
import Combine
import AppKit
import ServiceManagement

enum SettingsTab: String, CaseIterable, Identifiable {
    case scrolling
    case pointer
    case buttons
    case general

    var id: String { rawValue }

    var title: String {
        switch self {
        case .scrolling: return "Scrolling"
        case .pointer: return "Pointer"
        case .buttons: return "Buttons"
        case .general: return "General"
        }
    }

    /// Matches the exact icons extracted from LinearMouse Assets.car via REA
    var iconName: String {
        switch self {
        case .scrolling: return "arrow.up.and.down"
        case .pointer: return "cursorarrow"
        case .buttons: return "computermouse"
        case .general: return "gearshape.fill"
        }
    }
}

final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var config: AppConfiguration = AppConfiguration()
    @Published var selectedTab: SettingsTab = .scrolling
    @Published var selectedDevice: DeviceMatcher? = nil
    @Published var selectedAppBundleID: String? = nil
    @Published var selectedAppName: String? = nil

    @Published var connectedDevices: [ConnectedPointerDevice] = []
    @Published var accessibilityTrusted: Bool = false
    @Published var engineRunning: Bool = false
    @Published var liveScrollVelocity: Double = 0
    @Published var liveScrollActivePulses: Int = 0
    @Published var recentLogs: [String] = []
    @Published var statusBannerMessage: String? = nil

    private var saveWorkItem: DispatchWorkItem?
    private var accessibilityTimer: Timer?

    static var configDirectoryURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/gliss", isDirectory: true)
    }

    static var configFileURL: URL {
        configDirectoryURL.appendingPathComponent("config.json")
    }

    private init() {
        loadConfig()
        setupManagers()
    }

    private func setupManagers() {
        DeviceManager.shared.onDevicesChanged = { [weak self] devices in
            guard let self else { return }
            self.connectedDevices = devices
            if self.selectedDevice == nil, let firstMouse = devices.first(where: { $0.category == .mouse }) {
                // Keep global by default, but know active device for matching
                self.syncEngine(activeDeviceHint: firstMouse.matcher)
            } else {
                self.syncEngine()
            }
        }
        DeviceManager.shared.startMonitoring()

        EventTapManager.shared.onStatusChanged = { [weak self] running in
            DispatchQueue.main.async {
                self?.engineRunning = running
            }
        }
        SmoothScrollEngine.shared.onTelemetry = { [weak self] velocity, pulses in
            self?.liveScrollVelocity = velocity
            self?.liveScrollActivePulses = pulses
        }
        EventTapManager.shared.onLog = { [weak self] msg in
            DispatchQueue.main.async {
                guard let self else { return }
                self.recentLogs.append(msg)
                if self.recentLogs.count > 120 {
                    self.recentLogs.removeFirst(self.recentLogs.count - 120)
                }
            }
        }

        refreshAccessibilityAndStart()
        accessibilityTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.refreshAccessibilityAndStart()
        }
    }

    func refreshAccessibilityAndStart() {
        let trusted = AccessibilityHelper.isTrusted
        if trusted != accessibilityTrusted {
            accessibilityTrusted = trusted
        }
        if trusted && !EventTapManager.shared.isRunning {
            syncEngine()
            EventTapManager.shared.start()
        }
    }

    // MARK: - Current Scheme Binding (LinearMouse per-device / per-app model)

    var activeSchemeIndex: Int {
        if let idx = config.schemes.firstIndex(where: {
            $0.matcher.device == selectedDevice && $0.matcher.appBundleID == selectedAppBundleID
        }) {
            return idx
        }
        // Create scheme lazily if not present
        let newScheme = Scheme(
            matcher: SchemeMatcher(
                device: selectedDevice,
                appBundleID: selectedAppBundleID,
                appDisplayName: selectedAppName
            ),
            scrolling: defaultScrollingForSelection(),
            pointer: PointerConfig(),
            buttons: ButtonsConfig()
        )
        config.schemes.append(newScheme)
        scheduleSave()
        return config.schemes.count - 1
    }

    private func defaultScrollingForSelection() -> ScrollingConfig {
        var s = ScrollingConfig()
        if selectedDevice?.category == .trackpad {
            s.smooth.enabled = false
        }
        return s
    }

    var currentScheme: Scheme {
        get {
            if let idx = config.schemes.firstIndex(where: {
                $0.matcher.device == selectedDevice && $0.matcher.appBundleID == selectedAppBundleID
            }) {
                return config.schemes[idx]
            }
            return Scheme(
                matcher: SchemeMatcher(device: selectedDevice, appBundleID: selectedAppBundleID, appDisplayName: selectedAppName),
                scrolling: defaultScrollingForSelection()
            )
        }
        set {
            let idx = activeSchemeIndex
            config.schemes[idx] = newValue
            syncEngine()
            applyPointerIfEnabled()
            scheduleSave()
        }
    }

    var currentSchemeLabel: String {
        let devName = selectedDevice?.productName ?? "All Devices"
        let appName = selectedAppName ?? "All Apps"
        return "\(devName) · \(appName)"
    }

    func selectDevice(_ device: DeviceMatcher?) {
        selectedDevice = device
        syncEngine()
    }

    func selectApp(bundleID: String?, displayName: String?) {
        selectedAppBundleID = bundleID
        selectedAppName = displayName
        syncEngine()
    }

    func updateGeneral(_ transform: (inout GeneralConfig) -> Void) {
        var g = config.general
        transform(&g)
        config.general = g
        syncLaunchAtLogin()
        syncEngine()
        scheduleSave()
    }

    func applyPointerIfEnabled() {
        let scheme = currentScheme
        if scheme.pointer.enabled {
            let cat = selectedDevice?.category ?? .mouse
            DeviceManager.shared.applyPointerConfig(
                scheme.pointer,
                category: cat,
                protectTrackpad: config.general.ignoreTrackpadCompletely
            )
        }
    }

    func revertPointerToSystemDefaults() {
        let cat = selectedDevice?.category ?? .mouse
        DeviceManager.shared.revertPointerToSystemDefaults(category: cat)
        var s = currentScheme
        s.pointer.enabled = false
        s.pointer.disableAcceleration = false
        s.pointer.acceleration = 0.6875
        s.pointer.speed = 0.125
        currentScheme = s
        flashBanner("Reverted pointer settings to macOS defaults.")
    }

    // MARK: - Persistence & LinearMouse Import

    func loadConfig() {
        let url = Self.configFileURL
        guard FileManager.default.fileExists(atPath: url.path) else {
            // If first launch and user has ~/.config/linearmouse/linearmouse.json, offer clean defaults
            config = AppConfiguration()
            saveConfigNow()
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(AppConfiguration.self, from: data)
            self.config = decoded.schemes.isEmpty ? AppConfiguration() : decoded
            syncEngine()
        } catch {
            flashBanner("Failed to load config: \(error.localizedDescription)")
        }
    }

    func scheduleSave() {
        saveWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.saveConfigNow()
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    func saveConfigNow() {
        do {
            try FileManager.default.createDirectory(at: Self.configDirectoryURL, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(config)
            try data.write(to: Self.configFileURL, options: .atomic)
        } catch {
            print("Failed to save Gliss config: \(error)")
        }
    }

    func revealConfigInFinder() {
        saveConfigNow()
        NSWorkspace.shared.activateFileViewerSelecting([Self.configFileURL])
    }

    func importFromLinearMouse() {
        let lmURL = LinearMouseImporter.defaultPath
        guard FileManager.default.fileExists(atPath: lmURL.path) else {
            flashBanner("No LinearMouse config found at ~/.config/linearmouse/linearmouse.json")
            return
        }
        do {
            let imported = try LinearMouseImporter.importSchemes(from: lmURL)
            guard !imported.isEmpty else {
                flashBanner("LinearMouse config has no schemes to import.")
                return
            }
            // Merge into schemes, replacing matching device+app entries
            for scheme in imported {
                if let existingIdx = config.schemes.firstIndex(where: { $0.matcher == scheme.matcher }) {
                    config.schemes[existingIdx] = scheme
                } else {
                    config.schemes.append(scheme)
                }
            }
            saveConfigNow()
            syncEngine()
            flashBanner("Imported \(imported.count) scheme(s) from LinearMouse with Smooth Scroll ready!")
        } catch {
            flashBanner("Import failed: \(error.localizedDescription)")
        }
    }

    func syncEngine(activeDeviceHint: DeviceMatcher? = nil) {
        let activeDev = selectedDevice ?? activeDeviceHint ?? connectedDevices.first(where: { $0.category == .mouse })?.matcher
        EventTapManager.shared.updateConfiguration(config, activeDevice: activeDev)
    }

    private func syncLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            do {
                if config.general.launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Non-bundled dev binary may throw; ignore silently in dev mode
            }
        }
    }

    func flashBanner(_ message: String) {
        statusBannerMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
            if self?.statusBannerMessage == message {
                self?.statusBannerMessage = nil
            }
        }
    }
}
