import Foundation
import CoreGraphics
import CoreVideo

/// Hardware VSync-locked (CVDisplayLink) Apple Trackpad flywheel smooth scrolling engine.
/// Fires EXACTLY once per display refresh (60Hz / 120Hz ProMotion) in lockstep with
/// Chrome, Safari, and macOS WindowServer compositors — eliminating 0-2-0-2 frame judder.
/// Auto-stops CVDisplayLink when idle (0.0% CPU).
final class SmoothScrollEngine {
    static let shared = SmoothScrollEngine()

    /// Magic tag written to CGEventField.eventSourceUserData so our CGEventTap ignores synthetic events.
    static let syntheticEventTag: Int64 = 0x474C_4953_5353_4352 // "GLISSSCR"

    private let stateLock = NSLock()
    private var displayLink: CVDisplayLink?
    private var isDisplayLinkRunning = false

    // MARK: - Flywheel Inertia State (Trackpad Inertia Mode)
    private var flywheelVelX: Double = 0
    private var flywheelVelY: Double = 0
    private var smoothVelX: Double = 0
    private var smoothVelY: Double = 0
    private var flywheelFriction: Double = 6.2

    // MARK: - Spring & Easing Pulse State (Alternative Curves)
    private struct ScrollPulse {
        var totalX: Double
        var totalY: Double
        var emittedX: Double = 0
        var emittedY: Double = 0
        var elapsed: Double = 0
        var duration: Double
        var curve: SmoothScrollCurve
    }

    private var pulses: [ScrollPulse] = []
    private var springRemainingX: Double = 0
    private var springRemainingY: Double = 0
    private var springDampingRate: Double = 9.0

    // Sub-pixel remainder accumulation
    private var fractionalX: Double = 0
    private var fractionalY: Double = 0
    private var lastFlags: CGEventFlags = []

    // Rapid-flick momentum compounding
    private var lastWheelImpulseTime: CFAbsoluteTime = 0
    private var rapidStreak: Double = 0
    private var lastDirectionY: Double = 0
    private var lastDirectionX: Double = 0

    // VSync frame timing
    private var lastFrameTime: CFAbsoluteTime = 0
    private var lastTelemetryPush: CFAbsoluteTime = 0

    /// Live telemetry callback: (instantaneous velocity px/s, active impulse indicator)
    var onTelemetry: ((Double, Int) -> Void)?

    private init() {
        setupDisplayLink()
    }

    deinit {
        if let link = displayLink {
            CVDisplayLinkStop(link)
        }
    }

    private func setupDisplayLink() {
        var link: CVDisplayLink?
        let status = CVDisplayLinkCreateWithActiveCGDisplays(&link)
        guard status == kCVReturnSuccess, let link else { return }

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        CVDisplayLinkSetOutputCallback(link, { _, _, _, _, _, userInfo -> CVReturn in
            guard let userInfo else { return kCVReturnSuccess }
            let engine = Unmanaged<SmoothScrollEngine>.fromOpaque(userInfo).takeUnretainedValue()
            engine.vsyncTick()
            return kCVReturnSuccess
        }, refcon)

        self.displayLink = link
    }

    /// Push a discrete mouse wheel tick (already reversed & modifier-adjusted) into the VSync flywheel.
    func enqueue(deltaX: Double, deltaY: Double, config: SmoothScrollConfig, flags: CGEventFlags) {
        stateLock.lock()

        let now = CFAbsoluteTimeGetCurrent()
        let dtSinceLast = now - lastWheelImpulseTime
        lastWheelImpulseTime = now

        // Cancel opposite-axis residual glide on direction reversal for crisp responsiveness
        let signY = deltaY == 0 ? 0.0 : (deltaY > 0 ? 1.0 : -1.0)
        let signX = deltaX == 0 ? 0.0 : (deltaX > 0 ? 1.0 : -1.0)

        if signY != 0 && lastDirectionY != 0 && signY != lastDirectionY {
            cancelAxisYLocked()
            rapidStreak = 0
        }
        if signX != 0 && lastDirectionX != 0 && signX != lastDirectionX {
            cancelAxisXLocked()
            rapidStreak = 0
        }
        if signY != 0 { lastDirectionY = signY }
        if signX != 0 { lastDirectionX = signX }

        // Smooth rapid-flick momentum compounding
        if dtSinceLast > 0.004 && dtSinceLast < 0.24 {
            let cadence = min(1.0, (0.24 - dtSinceLast) / 0.20)
            rapidStreak = min(1.0, rapidStreak * 0.80 + cadence * 0.42)
        } else {
            rapidStreak = max(0, rapidStreak * 0.30)
        }

        let gain = 1.0 + (max(1.0, config.momentumGain) - 1.0) * (rapidStreak * rapidStreak * 0.6 + rapidStreak * 0.4)
        let targetX = deltaX * config.stepSize * gain
        let targetY = deltaY * config.stepSize * gain
        let durationSec = max(0.12, min(0.85, config.durationMs / 1000.0))

        lastFlags = flags

        switch config.curve {
        case .trackpadInertia:
            let lambda = max(3.4, min(15.0, 2.9 / durationSec))
            flywheelFriction = lambda
            let maxVel = 4800.0 * max(1.0, config.momentumGain / 2.2)
            flywheelVelX = max(-maxVel, min(maxVel, flywheelVelX + targetX * lambda))
            flywheelVelY = max(-maxVel, min(maxVel, flywheelVelY + targetY * lambda))

        case .springDamped:
            springRemainingX += targetX
            springRemainingY += targetY
            springDampingRate = max(4.0, min(20.0, 3.1 / durationSec))

        case .easeOutCubic, .easeOutQuint:
            pulses.append(ScrollPulse(
                totalX: targetX,
                totalY: targetY,
                duration: durationSec,
                curve: config.curve
            ))
            if pulses.count > 40 {
                pulses.removeFirst(pulses.count - 40)
            }
        }

        let shouldStart = !isDisplayLinkRunning
        if shouldStart {
            isDisplayLinkRunning = true
            lastFrameTime = now - (1.0 / 120.0)
        }
        let link = displayLink
        stateLock.unlock()

        if shouldStart, let link {
            CVDisplayLinkStart(link)
        }
    }

    func stopAll() {
        stateLock.lock()
        flywheelVelX = 0
        flywheelVelY = 0
        smoothVelX = 0
        smoothVelY = 0
        pulses.removeAll()
        springRemainingX = 0
        springRemainingY = 0
        fractionalX = 0
        fractionalY = 0
        rapidStreak = 0
        let shouldStop = isDisplayLinkRunning
        isDisplayLinkRunning = false
        let link = displayLink
        stateLock.unlock()

        if shouldStop, let link {
            CVDisplayLinkStop(link)
        }
    }

    private func cancelAxisYLocked() {
        flywheelVelY = 0
        smoothVelY = 0
        for i in pulses.indices { pulses[i].totalY = pulses[i].emittedY }
        springRemainingY = 0
        fractionalY = 0
    }

    private func cancelAxisXLocked() {
        flywheelVelX = 0
        smoothVelX = 0
        for i in pulses.indices { pulses[i].totalX = pulses[i].emittedX }
        springRemainingX = 0
        fractionalX = 0
    }

    /// Runs on CVDisplayLink's real-time hardware VSync thread — exact 1 event per display frame!
    private func vsyncTick() {
        stateLock.lock()

        let now = CFAbsoluteTimeGetCurrent()
        let dt = max(0.002, min(0.035, now - lastFrameTime))
        lastFrameTime = now

        var stepX: Double = 0
        var stepY: Double = 0

        // 1. Trackpad Flywheel Inertia (soft attack + viscous exponential coast)
        let flywheelActive = hypot(flywheelVelX, flywheelVelY) > 4.0 || hypot(smoothVelX, smoothVelY) > 4.0
        if flywheelActive {
            let attackAlpha = 1.0 - exp(-44.0 * dt)
            smoothVelX += (flywheelVelX - smoothVelX) * attackAlpha
            smoothVelY += (flywheelVelY - smoothVelY) * attackAlpha

            stepX += smoothVelX * dt
            stepY += smoothVelY * dt

            let drag = exp(-flywheelFriction * dt)
            flywheelVelX *= drag
            flywheelVelY *= drag

            if hypot(flywheelVelX, flywheelVelY) < 3.0 && hypot(smoothVelX, smoothVelY) < 4.0 {
                flywheelVelX = 0
                flywheelVelY = 0
                smoothVelX = 0
                smoothVelY = 0
            }
        }

        // 2. Spring-Damped remainder
        if abs(springRemainingX) > 0.05 || abs(springRemainingY) > 0.05 {
            let decay = 1.0 - exp(-springDampingRate * dt)
            let dx = springRemainingX * decay
            let dy = springRemainingY * decay
            stepX += dx
            stepY += dy
            springRemainingX -= dx
            springRemainingY -= dy
        } else {
            springRemainingX = 0
            springRemainingY = 0
        }

        // 3. Easing Pulses
        if !pulses.isEmpty {
            var nextPulses: [ScrollPulse] = []
            nextPulses.reserveCapacity(pulses.count)

            for var p in pulses {
                p.elapsed += dt
                let t = min(1.0, p.elapsed / p.duration)
                let eased: Double
                switch p.curve {
                case .easeOutQuint:
                    let inv = 1.0 - t
                    eased = 1.0 - inv * inv * inv * inv * inv
                default:
                    let inv = 1.0 - t
                    eased = 1.0 - inv * inv * inv
                }

                let desiredX = p.totalX * eased
                let desiredY = p.totalY * eased
                stepX += (desiredX - p.emittedX)
                stepY += (desiredY - p.emittedY)
                p.emittedX = desiredX
                p.emittedY = desiredY

                if t < 1.0 {
                    nextPulses.append(p)
                }
            }
            pulses = nextPulses
        }

        // 4. Accumulate fractional pixels and emit 1 crisp pixel event per display VSync frame
        fractionalX += stepX
        fractionalY += stepY

        let emitX = Int32(fractionalX.rounded(.towardZero))
        let emitY = Int32(fractionalY.rounded(.towardZero))
        fractionalX -= Double(emitX)
        fractionalY -= Double(emitY)

        let flags = lastFlags

        let stillMoving =
            hypot(flywheelVelX, flywheelVelY) > 3.0 ||
            hypot(smoothVelX, smoothVelY) > 4.0 ||
            !pulses.isEmpty ||
            abs(springRemainingX) > 0.05 ||
            abs(springRemainingY) > 0.05

        var shouldStop = false
        if !stillMoving {
            fractionalX = 0
            fractionalY = 0
            if isDisplayLinkRunning {
                isDisplayLinkRunning = false
                shouldStop = true
            }
        }

        var telemetryVelocity: Double? = nil
        if onTelemetry != nil && (shouldStop || now - lastTelemetryPush >= 0.04) {
            lastTelemetryPush = now
            telemetryVelocity = shouldStop ? 0 : (hypot(stepX, stepY) / dt)
        }

        let cb = onTelemetry
        let link = displayLink
        stateLock.unlock()

        // Post outside lock for minimum latency
        if emitX != 0 || emitY != 0 {
            postContinuousScroll(pxX: emitX, pxY: emitY, flags: flags)
        }

        if let vel = telemetryVelocity, let cb {
            let active = shouldStop ? 0 : 1
            DispatchQueue.main.async {
                cb(vel, active)
            }
        }

        if shouldStop, let link {
            CVDisplayLinkStop(link)
        }
    }

    private func postContinuousScroll(pxX: Int32, pxY: Int32, flags: CGEventFlags) {
        guard let event = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .pixel,
            wheelCount: 2,
            wheel1: pxY,
            wheel2: pxX,
            wheel3: 0
        ) else { return }

        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: Int64(pxY))
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: Int64(pxX))
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: Double(pxY))
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: Double(pxX))
        event.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventTag)

        if !flags.isEmpty {
            event.flags = flags
        }

        event.post(tap: .cgSessionEventTap)
    }
}
