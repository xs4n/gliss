import Foundation
import CoreGraphics

// MARK: - Top-Level Configuration

struct AppConfiguration: Codable, Equatable {
    var general: GeneralConfig = GeneralConfig()
    var schemes: [Scheme] = [Scheme.defaultGlobal]
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }
    var title: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

struct GeneralConfig: Codable, Equatable {
    var showInMenuBar: Bool = true
    var launchAtLogin: Bool = false
    var bypassEventsFromOtherApplications: Bool = false
    var autoSwitchToActiveDevice: Bool = true
    var ignoreTrackpadCompletely: Bool = true
    var appearanceMode: AppearanceMode = .light
    var verboseLogging: Bool = false

    init(
        showInMenuBar: Bool = true,
        launchAtLogin: Bool = false,
        bypassEventsFromOtherApplications: Bool = false,
        autoSwitchToActiveDevice: Bool = true,
        ignoreTrackpadCompletely: Bool = true,
        appearanceMode: AppearanceMode = .light,
        verboseLogging: Bool = false
    ) {
        self.showInMenuBar = showInMenuBar
        self.launchAtLogin = launchAtLogin
        self.bypassEventsFromOtherApplications = bypassEventsFromOtherApplications
        self.autoSwitchToActiveDevice = autoSwitchToActiveDevice
        self.ignoreTrackpadCompletely = ignoreTrackpadCompletely
        self.appearanceMode = appearanceMode
        self.verboseLogging = verboseLogging
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        showInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showInMenuBar) ?? true
        launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? false
        bypassEventsFromOtherApplications = try c.decodeIfPresent(Bool.self, forKey: .bypassEventsFromOtherApplications) ?? false
        autoSwitchToActiveDevice = try c.decodeIfPresent(Bool.self, forKey: .autoSwitchToActiveDevice) ?? true
        ignoreTrackpadCompletely = try c.decodeIfPresent(Bool.self, forKey: .ignoreTrackpadCompletely) ?? true
        appearanceMode = try c.decodeIfPresent(AppearanceMode.self, forKey: .appearanceMode) ?? .light
        verboseLogging = try c.decodeIfPresent(Bool.self, forKey: .verboseLogging) ?? false
    }
}

// MARK: - Scheme & Matching

struct Scheme: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var matcher: SchemeMatcher = SchemeMatcher()
    var scrolling: ScrollingConfig = ScrollingConfig()
    var pointer: PointerConfig = PointerConfig()
    var buttons: ButtonsConfig = ButtonsConfig()

    static let defaultGlobal = Scheme(
        matcher: SchemeMatcher(),
        scrolling: ScrollingConfig(),
        pointer: PointerConfig(),
        buttons: ButtonsConfig()
    )
}

struct SchemeMatcher: Codable, Equatable, Hashable {
    var device: DeviceMatcher?
    var appBundleID: String?
    var appDisplayName: String?

    var isGlobal: Bool {
        device == nil && appBundleID == nil
    }
}

enum DeviceCategory: String, Codable, CaseIterable {
    case mouse
    case trackpad

    var displayName: String {
        switch self {
        case .mouse: return "Mouse"
        case .trackpad: return "Trackpad"
        }
    }

    var symbolName: String {
        switch self {
        case .mouse: return "computermouse"
        case .trackpad: return "rectangle.and.hand.point.up.left"
        }
    }
}

struct DeviceMatcher: Codable, Equatable, Hashable {
    var vendorID: Int?
    var productID: Int?
    var productName: String
    var serialNumber: String?
    var category: DeviceCategory
}

// MARK: - Scrolling Configuration (Trackpad-Grade Flywheel Smooth Scroll + Full LinearMouse Controls)

enum ScrollAxis: String, CaseIterable, Identifiable {
    case vertical
    case horizontal

    var id: String { rawValue }
    var title: String {
        switch self {
        case .vertical: return "Vertical"
        case .horizontal: return "Horizontal"
        }
    }
}

enum ScrollingMode: String, Codable, CaseIterable, Identifiable {
    case accelerated
    case byLines
    case byPixels

    var id: String { rawValue }
    var title: String {
        switch self {
        case .accelerated: return "Accelerated"
        case .byLines: return "By Lines"
        case .byPixels: return "By Pixels"
        }
    }
}

enum SmoothScrollPreset: String, Codable, CaseIterable, Identifiable {
    case trackpad
    case butter
    case glide
    case precision
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trackpad: return "MacBook Trackpad"
        case .butter: return "Liquid Butter"
        case .glide: return "Balanced Glide"
        case .precision: return "Fine Control"
        case .custom: return "Custom"
        }
    }

    var shortTitle: String {
        switch self {
        case .trackpad: return "Trackpad"
        case .butter: return "Liquid"
        case .glide: return "Balanced"
        case .precision: return "Precision"
        case .custom: return "Custom"
        }
    }

    var tagline: String {
        switch self {
        case .trackpad: return "Authentic MacBook flywheel inertia with soft organic coasting."
        case .butter: return "Long, plush low-friction glide for effortless reading and feeds."
        case .glide: return "Fluid trackpad feel with a slightly quicker settle for code editors."
        case .precision: return "Softened micro-glide for design canvases and spreadsheets."
        case .custom: return "Your custom inertia, step distance, and momentum tuning."
        }
    }
}

enum SmoothScrollCurve: String, Codable, CaseIterable, Identifiable {
    case trackpadInertia
    case springDamped
    case easeOutQuint
    case easeOutCubic

    var id: String { rawValue }
    var title: String {
        switch self {
        case .trackpadInertia: return "Trackpad Inertia"
        case .springDamped: return "Spring Damped"
        case .easeOutQuint: return "Ease Out Quint"
        case .easeOutCubic: return "Ease Out Cubic"
        }
    }
}

struct SmoothScrollConfig: Codable, Equatable {
    var enabled: Bool = true
    var preset: SmoothScrollPreset = .trackpad
    /// Glide coast time in milliseconds (140...700). Higher = softer, longer Trackpad coast.
    var durationMs: Double = 460
    /// Base pixel travel per gentle wheel notch (16...120)
    var stepSize: Double = 68
    /// Flywheel momentum compounding on fast consecutive flicks (1.0...5.0)
    var momentumGain: Double = 3.0
    /// Physics curve model (default: continuous Apple Trackpad flywheel inertia)
    var curve: SmoothScrollCurve = .trackpadInertia
    /// Skip continuous trackpad gestures so macOS native inertia stays untouched
    var ignoreTrackpad: Bool = true

    mutating func applyPreset(_ newPreset: SmoothScrollPreset) {
        preset = newPreset
        switch newPreset {
        case .trackpad:
            // Authentic Apple Trackpad feel: soft attack, organic viscous coast, natural flick momentum
            durationMs = 460
            stepSize = 68
            momentumGain = 3.0
            curve = .trackpadInertia
        case .butter:
            // Extra-plush liquid glide for long browsing & reading
            durationMs = 580
            stepSize = 82
            momentumGain = 3.6
            curve = .trackpadInertia
        case .glide:
            // Responsive everyday glide ideal for Xcode / VS Code / Terminal
            durationMs = 360
            stepSize = 58
            momentumGain = 2.4
            curve = .springDamped
        case .precision:
            // Gentle damped settle without harsh wheel ratcheting
            durationMs = 250
            stepSize = 42
            momentumGain = 1.6
            curve = .easeOutQuint
        case .custom:
            break
        }
    }
}

struct DirectionalScrollConfig: Codable, Equatable {
    var reverse: Bool = false
    var mode: ScrollingMode = .accelerated
    /// 0.0 ... 10.0 (1.0 = system default)
    var acceleration: Double = 1.0
    /// 0.0 ... 128.0 (0.0 = system default)
    var speed: Double = 0.0
    /// Auto distance flag for By Lines / By Pixels
    var distanceAuto: Bool = true
    /// Custom line count (1...12) when mode == .byLines
    var distanceLines: Double = 3.0
    /// Custom pixel distance (12...180) when mode == .byPixels
    var distancePixels: Double = 36.0
}

enum ModifierKeyType: String, Codable, CaseIterable, Identifiable {
    case shift
    case control
    case option
    case command

    var id: String { rawValue }
    var title: String {
        switch self {
        case .shift: return "Shift (⇧)"
        case .control: return "Control (⌃)"
        case .option: return "Option (⌥)"
        case .command: return "Command (⌘)"
        }
    }

    var flag: CGEventFlags {
        switch self {
        case .shift: return .maskShift
        case .control: return .maskControl
        case .option: return .maskAlternate
        case .command: return .maskCommand
        }
    }
}

enum ModifierActionKind: String, Codable, CaseIterable, Identifiable {
    case noAction
    case ignore
    case alterOrientation
    case changeSpeed
    case zoom

    var id: String { rawValue }
    var title: String {
        switch self {
        case .noAction: return "No action"
        case .ignore: return "Ignore modifier"
        case .alterOrientation: return "Alter orientation"
        case .changeSpeed: return "Change speed"
        case .zoom: return "Zoom"
        }
    }
}

struct ModifierKeyConfig: Codable, Equatable {
    var kind: ModifierActionKind = .noAction
    var speedScale: Double = 2.0
}

struct ModifierKeysConfig: Codable, Equatable {
    var shift: ModifierKeyConfig = ModifierKeyConfig(kind: .alterOrientation, speedScale: 1.0)
    var control: ModifierKeyConfig = ModifierKeyConfig()
    var option: ModifierKeyConfig = ModifierKeyConfig()
    var command: ModifierKeyConfig = ModifierKeyConfig()

    subscript(key: ModifierKeyType) -> ModifierKeyConfig {
        get {
            switch key {
            case .shift: return shift
            case .control: return control
            case .option: return option
            case .command: return command
            }
        }
        set {
            switch key {
            case .shift: shift = newValue
            case .control: control = newValue
            case .option: option = newValue
            case .command: command = newValue
            }
        }
    }
}

struct ScrollingConfig: Codable, Equatable {
    var vertical: DirectionalScrollConfig = DirectionalScrollConfig()
    var horizontal: DirectionalScrollConfig = DirectionalScrollConfig()
    var copyHorizontalFromVertical: Bool = false
    var smooth: SmoothScrollConfig = SmoothScrollConfig()
    var modifiers: ModifierKeysConfig = ModifierKeysConfig()

    func effectiveConfig(for axis: ScrollAxis) -> DirectionalScrollConfig {
        switch axis {
        case .vertical:
            return vertical
        case .horizontal:
            return copyHorizontalFromVertical ? vertical : horizontal
        }
    }
}

// MARK: - Pointer Configuration

struct PointerConfig: Codable, Equatable {
    var enabled: Bool = false
    var disableAcceleration: Bool = false
    /// 0.0 ... 20.0 (macOS default ~0.6875 - 1.5)
    var acceleration: Double = 0.6875
    /// 0.0 ... 1.0
    var speed: Double = 0.125
}

// MARK: - Buttons Configuration

enum MouseButtonTarget: Int, Codable, CaseIterable, Identifiable {
    case left = 0
    case right = 1
    case middle = 2
    case back = 3
    case forward = 4

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .left: return "Left click"
        case .right: return "Right click"
        case .middle: return "Middle click"
        case .back: return "Button #4 (Back)"
        case .forward: return "Button #5 (Forward)"
        }
    }
}

enum ButtonActionKind: String, Codable, CaseIterable, Identifiable {
    case defaultAction
    case noAction
    case missionControl
    case appWindows
    case showDesktop
    case launchpad
    case spaceLeft
    case spaceRight
    case back
    case forward
    case playPause
    case volumeUp
    case volumeDown
    case mute
    case keyboardShortcut
    case runCommand

    var id: String { rawValue }
    var title: String {
        switch self {
        case .defaultAction: return "Default action"
        case .noAction: return "No action"
        case .missionControl: return "Mission Control"
        case .appWindows: return "Application windows"
        case .showDesktop: return "Show desktop"
        case .launchpad: return "Launchpad"
        case .spaceLeft: return "Move left a space"
        case .spaceRight: return "Move right a space"
        case .back: return "Back (⌘[)"
        case .forward: return "Forward (⌘])"
        case .playPause: return "Play / pause"
        case .volumeUp: return "Increase volume"
        case .volumeDown: return "Decrease volume"
        case .mute: return "Mute / unmute"
        case .keyboardShortcut: return "Keyboard shortcut..."
        case .runCommand: return "Run shell command..."
        }
    }
}

struct ButtonMapping: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var button: MouseButtonTarget = .middle
    var requireCommand: Bool = false
    var requireOption: Bool = false
    var requireControl: Bool = false
    var requireShift: Bool = false
    var action: ButtonActionKind = .missionControl
    var shellCommand: String = ""
    var keyCode: Int = 0
    var keyDisplay: String = ""
    var shortcutCommand: Bool = true
    var shortcutShift: Bool = false
    var shortcutOption: Bool = false
    var shortcutControl: Bool = false

    var triggerDescription: String {
        var parts: [String] = []
        if requireControl { parts.append("⌃") }
        if requireOption { parts.append("⌥") }
        if requireShift { parts.append("⇧") }
        if requireCommand { parts.append("⌘") }
        parts.append(button.title)
        return parts.joined(separator: " ")
    }

    var actionDescription: String {
        switch action {
        case .runCommand:
            return shellCommand.isEmpty ? "Run shell command" : "Run: \(shellCommand)"
        case .keyboardShortcut:
            var mods = ""
            if shortcutControl { mods += "⌃" }
            if shortcutOption { mods += "⌥" }
            if shortcutShift { mods += "⇧" }
            if shortcutCommand { mods += "⌘" }
            let key = keyDisplay.isEmpty ? "Key(\(keyCode))" : keyDisplay
            return "Shortcut: \(mods)\(key)"
        default:
            return action.title
        }
    }
}

struct ClickDebouncingConfig: Codable, Equatable {
    var enabled: Bool = false
    var timeoutMs: Double = 50
    var resetTimerOnMouseUp: Bool = false
    var buttons: [MouseButtonTarget] = [.left, .right, .middle]
}

struct ButtonsConfig: Codable, Equatable {
    var universalBackForward: Bool = false
    var clickDebouncing: ClickDebouncingConfig = ClickDebouncingConfig()
    var mappings: [ButtonMapping] = []
}

// MARK: - LinearMouse JSON Importer (~/.config/linearmouse/linearmouse.json)

enum LinearMouseImporter {
    static var defaultPath: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/linearmouse/linearmouse.json")
    }

    static func importSchemes(from url: URL = defaultPath) throws -> [Scheme] {
        let data = try Data(contentsOf: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawSchemes = root["schemes"] as? [[String: Any]] else {
            return []
        }

        var result: [Scheme] = []
        for item in rawSchemes {
            var scheme = Scheme()
            if let cond = item["if"] as? [String: Any] {
                if let appID = cond["app"] as? String {
                    scheme.matcher.appBundleID = appID
                    scheme.matcher.appDisplayName = appID.components(separatedBy: ".").last ?? appID
                }
                if let dev = cond["device"] as? [String: Any],
                   let productName = dev["productName"] as? String {
                    let vendorID = parseHexOrInt(dev["vendorID"])
                    let productID = parseHexOrInt(dev["productID"])
                    let catStr = (dev["category"] as? String) ?? "mouse"
                    let cat = DeviceCategory(rawValue: catStr) ?? .mouse
                    scheme.matcher.device = DeviceMatcher(
                        vendorID: vendorID,
                        productID: productID,
                        productName: productName,
                        serialNumber: dev["serialNumber"] as? String,
                        category: cat
                    )
                }
            }

            if let scrolling = item["scrolling"] as? [String: Any] {
                if let revBool = scrolling["reverse"] as? Bool {
                    scheme.scrolling.vertical.reverse = revBool
                    scheme.scrolling.horizontal.reverse = revBool
                } else if let revDict = scrolling["reverse"] as? [String: Any] {
                    scheme.scrolling.vertical.reverse = (revDict["vertical"] as? Bool) ?? false
                    scheme.scrolling.horizontal.reverse = (revDict["horizontal"] as? Bool) ?? false
                }

                if let accel = scrolling["acceleration"] as? [String: Any] {
                    if let v = toDouble(accel["vertical"]) {
                        scheme.scrolling.vertical.acceleration = v
                    }
                    if let h = toDouble(accel["horizontal"]) {
                        scheme.scrolling.horizontal.acceleration = h
                    }
                } else if let v = toDouble(scrolling["acceleration"]) {
                    scheme.scrolling.vertical.acceleration = v
                }

                if let speed = scrolling["speed"] as? [String: Any] {
                    if let v = toDouble(speed["vertical"]) {
                        scheme.scrolling.vertical.speed = v
                    }
                    if let h = toDouble(speed["horizontal"]) {
                        scheme.scrolling.horizontal.speed = h
                    }
                }

                if scheme.matcher.device?.category == .trackpad {
                    scheme.scrolling.smooth.enabled = false
                }
            }

            if let pointer = item["pointer"] as? [String: Any] {
                scheme.pointer.enabled = true
                if let disable = pointer["disableAcceleration"] as? Bool {
                    scheme.pointer.disableAcceleration = disable
                }
                if let acc = toDouble(pointer["acceleration"]) {
                    scheme.pointer.acceleration = acc
                }
                if let spd = toDouble(pointer["speed"]) {
                    scheme.pointer.speed = spd
                }
            }

            if let buttons = item["buttons"] as? [String: Any] {
                if let ubf = buttons["universalBackForward"] as? Bool {
                    scheme.buttons.universalBackForward = ubf
                }
            }

            result.append(scheme)
        }
        return result
    }

    private static func parseHexOrInt(_ value: Any?) -> Int? {
        if let n = value as? Int { return n }
        if let s = value as? String {
            if s.lowercased().hasPrefix("0x") {
                return Int(s.dropFirst(2), radix: 16)
            }
            return Int(s)
        }
        return nil
    }

    private static func toDouble(_ value: Any?) -> Double? {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        return nil
    }
}
