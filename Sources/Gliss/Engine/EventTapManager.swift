import Foundation
import CoreGraphics
import AppKit
import IOKit
import Darwin

/// Hardware-level trackpad sender detector using IOKit registry lookup (cached in O(1) dictionary)
/// so trackpad clicks, gestures, and scrolls are never touched when Trackpad Protection is enabled.
private final class TrackpadEventDetector {
    typealias CGEventCopyIOHIDEventFn = @convention(c) (CGEvent) -> Unmanaged<CFTypeRef>?
    typealias IOHIDEventGetSenderIDFn = @convention(c) (CFTypeRef) -> UInt64

    private let copyHIDEvent: CGEventCopyIOHIDEventFn?
    private let getSenderID: IOHIDEventGetSenderIDFn?
    private var senderCache: [UInt64: Bool] = [:]
    private let cacheLock = NSLock()

    init() {
        let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
        if let sym = dlsym(rtldDefault, "CGEventCopyIOHIDEvent") {
            copyHIDEvent = unsafeBitCast(sym, to: CGEventCopyIOHIDEventFn.self)
        } else {
            copyHIDEvent = nil
        }
        if let sym = dlsym(rtldDefault, "IOHIDEventGetSenderID") {
            getSenderID = unsafeBitCast(sym, to: IOHIDEventGetSenderIDFn.self)
        } else {
            getSenderID = nil
        }
    }

    func isTrackpadHardwareEvent(_ event: CGEvent) -> Bool {
        guard let copyHIDEvent, let getSenderID,
              let unmanagedHID = copyHIDEvent(event) else {
            return false
        }
        // Release the +1 Copy-rule CFTypeRef cleanly via takeRetainedValue()
        let hidEvent = unmanagedHID.takeRetainedValue()
        let senderID = getSenderID(hidEvent)
        guard senderID != 0 else { return false }

        cacheLock.lock()
        if let cached = senderCache[senderID] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()

        let detected = queryIORegistryIsTrackpad(senderID: senderID)

        cacheLock.lock()
        senderCache[senderID] = detected
        cacheLock.unlock()
        return detected
    }

    private func queryIORegistryIsTrackpad(senderID: UInt64) -> Bool {
        guard let matching = IORegistryEntryIDMatching(senderID) else { return false }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }

        // IMPORTANT: Check ONLY the HID device's own properties (never walk up to parent
        // Bluetooth/USB controllers, which have Built-In = true on MacBooks!).
        if let product = IORegistryEntryCreateCFProperty(
            service,
            "Product" as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String {
            let lower = product.lowercased()
            if lower.contains("trackpad") || lower.contains("touchpad") || lower.contains("magic trackpad") {
                return true
            }
            // Known external mouse / non-trackpad product name
            return false
        }

        // Apple Multitouch Trackpad specific property on the device itself
        if let mtBuiltIn = IORegistryEntryCreateCFProperty(
            service,
            "MT Built-In" as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? Bool, mtBuiltIn {
            return true
        }

        return false
    }
}

/// Global CGEventTap engine reproducing LinearMouse's transformer pipeline
/// (Reverse, Linear/Accelerated scrolling, Modifiers, Click Debouncing, Universal Back/Forward, Button Mappings)
/// plus the new SmoothScrollEngine integration.
final class EventTapManager {
    static let shared = EventTapManager()

    private let trackpadDetector = TrackpadEventDetector()
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var tapThread: Thread?
    private var tapRunLoop: CFRunLoop?
    private(set) var isRunning: Bool = false

    private let lock = NSLock()
    private var configSnapshot = AppConfiguration()
    private var activeDeviceMatcher: DeviceMatcher?
    private var cachedFrontmostAppID: String?
    private var lastClickTimestampsNs: [Int: UInt64] = [:]
    private var interceptedWheelCount: Int = 0

    var onStatusChanged: ((Bool) -> Void)?
    var onLog: ((String) -> Void)?

    private init() {
        cachedFrontmostAppID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.lock.lock()
            self?.cachedFrontmostAppID = app?.bundleIdentifier
            self?.lock.unlock()
        }
    }

    func updateConfiguration(_ config: AppConfiguration, activeDevice: DeviceMatcher?) {
        lock.lock()
        self.configSnapshot = config
        self.activeDeviceMatcher = activeDevice
        lock.unlock()
    }

    @discardableResult
    func start() -> Bool {
        if isRunning { return true }
        guard AccessibilityHelper.isTrusted else {
            writeDiagnosticStatus(trusted: false, running: false)
            onStatusChanged?(false)
            return false
        }

        let mask: CGEventMask =
            (1 << CGEventType.scrollWheel.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.rightMouseUp.rawValue) |
            (1 << CGEventType.otherMouseDown.rawValue) |
            (1 << CGEventType.otherMouseUp.rawValue)

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { proxy, type, event, refcon -> Unmanaged<CGEvent>? in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let mgr = Unmanaged<EventTapManager>.fromOpaque(refcon).takeUnretainedValue()
                return mgr.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: refcon
        ) else {
            isRunning = false
            writeDiagnosticStatus(trusted: true, running: false)
            onStatusChanged?(false)
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.eventTap = tap
        self.runLoopSource = source
        self.isRunning = true

        // Run CGEventTap on its OWN dedicated high-priority thread & CFRunLoop
        // so UI rendering on Main Thread NEVER delays or stutters scroll events!
        let thread = Thread { [weak self] in
            guard let self, let source else { return }
            let rl = CFRunLoopGetCurrent()
            self.lock.lock()
            self.tapRunLoop = rl
            self.lock.unlock()
            CFRunLoopAddSource(rl, source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            CFRunLoopRun()
        }
        thread.name = "com.local.gliss.eventtap"
        thread.qualityOfService = .userInteractive
        self.tapThread = thread
        thread.start()

        writeDiagnosticStatus(trusted: true, running: true)
        onStatusChanged?(true)
        return true
    }

    func stop() {
        SmoothScrollEngine.shared.stopAll()
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        lock.lock()
        let rl = tapRunLoop
        tapRunLoop = nil
        lock.unlock()
        if let rl, let source = runLoopSource {
            CFRunLoopRemoveSource(rl, source, .commonModes)
            CFRunLoopStop(rl)
        }
        tapThread = nil
        eventTap = nil
        runLoopSource = nil
        isRunning = false
        onStatusChanged?(false)
    }

    private func writeDiagnosticStatus(trusted: Bool, running: Bool) {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/gliss", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("status.txt")
        let text = "trusted=\(trusted) tapRunning=\(running) wheelEvents=\(interceptedWheelCount)\n"
        try? text.write(to: url, atomically: true, encoding: .utf8)
    }

    // MARK: - Event Callback

    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        // Never intercept our own synthetic smooth-scroll or button events
        if event.getIntegerValueField(.eventSourceUserData) == SmoothScrollEngine.syntheticEventTag {
            return Unmanaged.passUnretained(event)
        }

        lock.lock()
        let config = configSnapshot
        let activeDev = activeDeviceMatcher
        let frontAppID = cachedFrontmostAppID
        lock.unlock()

        // STRICT TRACKPAD ISOLATION:
        // Never touch ANY event coming from a MacBook Trackpad / Magic Trackpad:
        // - For scroll events: macOS Trackpad gestures ALWAYS have isContinuous != 0 OR scrollPhase != 0 OR momentumPhase != 0.
        //   Discrete mouse wheels (USB & Bluetooth, e.g. Pebble M350s) ALWAYS have all three == 0.
        // - For button events: check hardware IOHID device property (never parent controller!).
        if config.general.ignoreTrackpadCompletely {
            if type == .scrollWheel {
                let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
                let scrollPhase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
                let momentumPhase = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
                if isContinuous || scrollPhase != 0 || momentumPhase != 0 {
                    return Unmanaged.passUnretained(event)
                }
            } else if trackpadDetector.isTrackpadHardwareEvent(event) {
                return Unmanaged.passUnretained(event)
            }
        }

        // Optional bypass for events synthesized by other apps (e.g. Logi Options+)
        if config.general.bypassEventsFromOtherApplications {
            let sourcePID = event.getIntegerValueField(.eventSourceUnixProcessID)
            if sourcePID != 0 && sourcePID != Int64(ProcessInfo.processInfo.processIdentifier) {
                return Unmanaged.passUnretained(event)
            }
        }

        let scheme = resolveScheme(in: config, activeDevice: activeDev, frontAppID: frontAppID)

        switch type {
        case .scrollWheel:
            return handleScrollEvent(event, scheme: scheme, verbose: config.general.verboseLogging)
        case .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .otherMouseDown, .otherMouseUp:
            return handleButtonEvent(type: type, event: event, scheme: scheme, verbose: config.general.verboseLogging)
        default:
            return Unmanaged.passUnretained(event)
        }
    }

    // MARK: - Scheme Matching (most specific wins: device+app > app > device > global)

    private func resolveScheme(in config: AppConfiguration, activeDevice: DeviceMatcher?, frontAppID: String?) -> Scheme {

        var bestScheme: Scheme?
        var bestScore = -1

        for scheme in config.schemes {
            var score = 0
            if let devMatch = scheme.matcher.device {
                guard let active = activeDevice else { continue }
                let vidMatch = (devMatch.vendorID == nil || devMatch.vendorID == active.vendorID)
                let pidMatch = (devMatch.productID == nil || devMatch.productID == active.productID)
                let nameMatch = devMatch.productName.isEmpty || devMatch.productName == active.productName
                guard vidMatch && pidMatch && nameMatch else { continue }
                score += 2
            }
            if let appMatch = scheme.matcher.appBundleID {
                guard appMatch == frontAppID else { continue }
                score += 4
            }
            if score > bestScore {
                bestScore = score
                bestScheme = scheme
            }
        }
        return bestScheme ?? config.schemes.first ?? Scheme.defaultGlobal
    }

    // MARK: - Scrolling Pipeline

    private func handleScrollEvent(_ event: CGEvent, scheme: Scheme, verbose: Bool) -> Unmanaged<CGEvent>? {
        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        let scrollPhase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
        let momentumPhase = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
        let isTrackpadGesture = isContinuous || scrollPhase != 0 || momentumPhase != 0

        let scrolling = scheme.scrolling
        // Secondary scheme-level guard: if Ignore Trackpad is active, pass trackpad scrolls untouched
        if scrolling.smooth.ignoreTrackpad && isTrackpadGesture {
            return Unmanaged.passUnretained(event)
        }

        let vCfg = scrolling.effectiveConfig(for: .vertical)
        let hCfg = scrolling.effectiveConfig(for: .horizontal)

        // Read raw wheel deltas
        var deltaY = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1)
        var deltaX = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis2)
        let rawLineY = Double(event.getIntegerValueField(.scrollWheelEventDeltaAxis1))
        let rawLineX = Double(event.getIntegerValueField(.scrollWheelEventDeltaAxis2))

        // For discrete mice, line delta is often cleaner (±1, ±2...) than macOS pre-accelerated point delta
        let discreteY = rawLineY != 0 ? rawLineY : (deltaY == 0 ? 0 : (deltaY > 0 ? 1.0 : -1.0))
        let discreteX = rawLineX != 0 ? rawLineX : (deltaX == 0 ? 0 : (deltaX > 0 ? 1.0 : -1.0))

        // 1. Evaluate Modifier Keys
        var speedMultiplier: Double = 1.0
        var alterOrientation = false
        var triggerZoom = false
        var outFlags = event.flags

        for mod in ModifierKeyType.allCases {
            if event.flags.contains(mod.flag) {
                let modCfg = scrolling.modifiers[mod]
                switch modCfg.kind {
                case .noAction:
                    break
                case .ignore:
                    outFlags.remove(mod.flag)
                case .alterOrientation:
                    alterOrientation = true
                    outFlags.remove(mod.flag)
                case .changeSpeed:
                    speedMultiplier *= max(0.1, modCfg.speedScale)
                    outFlags.remove(mod.flag)
                case .zoom:
                    triggerZoom = true
                }
            }
        }

        if triggerZoom {
            // Convert scroll tick to Command + / Command - zoom
            let zoomIn = (rawLineY != 0 ? rawLineY : deltaY) > 0
            postKeyboardShortcut(keyCode: zoomIn ? 24 : 27, flags: .maskCommand)
            return nil
        }

        // 2. Smooth Scrolling Mode (our signature addition!)
        if scrolling.smooth.enabled && (!scrolling.smooth.ignoreTrackpad || !isContinuous) {
            var unitY = discreteY
            var unitX = discreteX

            if alterOrientation {
                let tmp = unitY
                unitY = unitX
                unitX = tmp
            }

            if vCfg.reverse { unitY = -unitY }
            if hCfg.reverse { unitX = -unitX }

            // Respect per-axis acceleration multiplier gently on top of smooth step size
            let vScale = (vCfg.mode == .accelerated) ? max(0.1, vCfg.acceleration) : 1.0
            let hScale = (hCfg.mode == .accelerated) ? max(0.1, hCfg.acceleration) : 1.0

            unitY *= vScale * speedMultiplier
            unitX *= hScale * speedMultiplier

            if unitX != 0 || unitY != 0 {
                interceptedWheelCount += 1
                if interceptedWheelCount <= 5 || interceptedWheelCount % 25 == 0 {
                    writeDiagnosticStatus(trusted: true, running: true)
                }
                SmoothScrollEngine.shared.enqueue(
                    deltaX: unitX,
                    deltaY: unitY,
                    config: scrolling.smooth,
                    flags: outFlags
                )
            }
            return nil
        }

        // 3. Classic LinearMouse Mode (Non-Smooth or Trackpad pass-through)
        if alterOrientation {
            let tmpP = deltaY; deltaY = deltaX; deltaX = tmpP
        }

        event.flags = outFlags

        // Vertical axis
        if deltaY != 0 || rawLineY != 0 {
            let sign: Double = vCfg.reverse ? -1.0 : 1.0
            switch vCfg.mode {
            case .accelerated:
                let scaledP = deltaY * sign * vCfg.acceleration * speedMultiplier + (sign * (deltaY > 0 ? 1 : -1) * vCfg.speed)
                let scaledL = Int64((rawLineY * sign * vCfg.acceleration * speedMultiplier).rounded())
                event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: scaledL == 0 && rawLineY != 0 ? Int64(sign * (rawLineY > 0 ? 1 : -1)) : scaledL)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: scaledP)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: scaledP)
            case .byLines:
                let lines = vCfg.distanceAuto ? 3.0 : vCfg.distanceLines
                let dir = (rawLineY >= 0 ? 1.0 : -1.0) * sign
                let val = Int64((dir * lines * speedMultiplier).rounded())
                event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 0)
                event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: val)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: Double(val) * 10.0)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: Double(val) * 10.0)
            case .byPixels:
                let px = (vCfg.distanceAuto ? 36.0 : vCfg.distancePixels) * speedMultiplier
                let dir = (rawLineY >= 0 ? 1.0 : -1.0) * sign
                let val = dir * px
                event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: val)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: val)
            }
        }

        // Horizontal axis
        if deltaX != 0 || rawLineX != 0 {
            let sign: Double = hCfg.reverse ? -1.0 : 1.0
            switch hCfg.mode {
            case .accelerated:
                let scaledP = deltaX * sign * hCfg.acceleration * speedMultiplier + (sign * (deltaX > 0 ? 1 : -1) * hCfg.speed)
                let scaledL = Int64((rawLineX * sign * hCfg.acceleration * speedMultiplier).rounded())
                event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: scaledL == 0 && rawLineX != 0 ? Int64(sign * (rawLineX > 0 ? 1 : -1)) : scaledL)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: scaledP)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: scaledP)
            case .byLines:
                let lines = hCfg.distanceAuto ? 3.0 : hCfg.distanceLines
                let dir = (rawLineX >= 0 ? 1.0 : -1.0) * sign
                let val = Int64((dir * lines * speedMultiplier).rounded())
                event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 0)
                event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: val)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: Double(val) * 10.0)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: Double(val) * 10.0)
            case .byPixels:
                let px = (hCfg.distanceAuto ? 36.0 : hCfg.distancePixels) * speedMultiplier
                let dir = (rawLineX >= 0 ? 1.0 : -1.0) * sign
                let val = dir * px
                event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
                event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: val)
                event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: val)
            }
        }

        if verbose {
            onLog?("Scroll isContinuous=\(isContinuous) dY=\(deltaY) dX=\(deltaX)")
        }

        return Unmanaged.passUnretained(event)
    }

    // MARK: - Buttons Pipeline

    private func handleButtonEvent(type: CGEventType, event: CGEvent, scheme: Scheme, verbose: Bool) -> Unmanaged<CGEvent>? {
        let buttonNumber: Int
        let isDown: Bool

        switch type {
        case .leftMouseDown:   buttonNumber = 0; isDown = true
        case .leftMouseUp:     buttonNumber = 0; isDown = false
        case .rightMouseDown:  buttonNumber = 1; isDown = true
        case .rightMouseUp:    buttonNumber = 1; isDown = false
        case .otherMouseDown:  buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber)); isDown = true
        case .otherMouseUp:    buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber)); isDown = false
        default:
            return Unmanaged.passUnretained(event)
        }

        // 1. Click Debouncing
        let debounce = scheme.buttons.clickDebouncing
        if debounce.enabled, let target = MouseButtonTarget(rawValue: buttonNumber), debounce.buttons.contains(target) {
            let nowNs = DispatchTime.now().uptimeNanoseconds
            let timeoutNs = UInt64(max(1, debounce.timeoutMs) * 1_000_000)

            if isDown {
                if let lastNs = lastClickTimestampsNs[buttonNumber], nowNs - lastNs < timeoutNs {
                    if verbose { onLog?("Debounced button #\(buttonNumber)") }
                    return nil
                }
                lastClickTimestampsNs[buttonNumber] = nowNs
            } else if debounce.resetTimerOnMouseUp {
                lastClickTimestampsNs[buttonNumber] = nowNs
            }
        }

        // 2. Custom Button Mappings
        let flags = event.flags
        for mapping in scheme.buttons.mappings {
            guard mapping.button.rawValue == buttonNumber else { continue }
            guard flags.contains(.maskCommand) == mapping.requireCommand,
                  flags.contains(.maskAlternate) == mapping.requireOption,
                  flags.contains(.maskControl) == mapping.requireControl,
                  flags.contains(.maskShift) == mapping.requireShift else {
                continue
            }

            if mapping.action == .defaultAction {
                return Unmanaged.passUnretained(event)
            }
            if isDown {
                executeButtonAction(mapping)
            }
            return nil
        }

        // 3. Universal Back & Forward (Side buttons #3 and #4)
        if scheme.buttons.universalBackForward && (buttonNumber == 3 || buttonNumber == 4) {
            if isDown {
                // Standard macOS Back (⌘[ -> keyCode 33) / Forward (⌘] -> keyCode 30)
                let keyCode: CGKeyCode = (buttonNumber == 3) ? 33 : 30
                postKeyboardShortcut(keyCode: keyCode, flags: .maskCommand)
            }
            return nil
        }

        return Unmanaged.passUnretained(event)
    }

    private func executeButtonAction(_ mapping: ButtonMapping) {
        switch mapping.action {
        case .defaultAction, .noAction:
            break
        case .missionControl:
            postKeyboardShortcut(keyCode: 126, flags: .maskControl) // ⌃↑
        case .appWindows:
            postKeyboardShortcut(keyCode: 125, flags: .maskControl) // ⌃↓
        case .showDesktop:
            postKeyboardShortcut(keyCode: 103, flags: []) // F11
        case .launchpad:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Launchpad.app"))
        case .spaceLeft:
            postKeyboardShortcut(keyCode: 123, flags: .maskControl) // ⌃←
        case .spaceRight:
            postKeyboardShortcut(keyCode: 124, flags: .maskControl) // ⌃→
        case .back:
            postKeyboardShortcut(keyCode: 33, flags: .maskCommand) // ⌘[
        case .forward:
            postKeyboardShortcut(keyCode: 30, flags: .maskCommand) // ⌘]
        case .playPause:
            postMediaKey(16) // NX_KEYTYPE_PLAY
        case .volumeUp:
            postMediaKey(0)  // NX_KEYTYPE_SOUND_UP
        case .volumeDown:
            postMediaKey(1)  // NX_KEYTYPE_SOUND_DOWN
        case .mute:
            postMediaKey(7)  // NX_KEYTYPE_MUTE
        case .keyboardShortcut:
            var flags: CGEventFlags = []
            if mapping.shortcutCommand { flags.insert(.maskCommand) }
            if mapping.shortcutShift { flags.insert(.maskShift) }
            if mapping.shortcutOption { flags.insert(.maskAlternate) }
            if mapping.shortcutControl { flags.insert(.maskControl) }
            postKeyboardShortcut(keyCode: CGKeyCode(mapping.keyCode), flags: flags)
        case .runCommand:
            let cmd = mapping.shellCommand.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cmd.isEmpty else { return }
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
                proc.arguments = ["-c", cmd]
                try? proc.run()
            }
        }
    }

    private func postKeyboardShortcut(keyCode: CGKeyCode, flags: CGEventFlags) {
        let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false)
        down?.flags = flags
        up?.flags = flags
        down?.setIntegerValueField(.eventSourceUserData, value: SmoothScrollEngine.syntheticEventTag)
        up?.setIntegerValueField(.eventSourceUserData, value: SmoothScrollEngine.syntheticEventTag)
        down?.post(tap: .cgSessionEventTap)
        up?.post(tap: .cgSessionEventTap)
    }

    private func postMediaKey(_ keyType: Int32) {
        func send(down: Bool) {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xa00 : 0xb00)
            let data1 = Int((keyType << 16) | (down ? 0xa00 : 0xb00))
            let ev = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            )
            ev?.cgEvent?.post(tap: .cgSessionEventTap)
        }
        send(down: true)
        send(down: false)
    }
}
