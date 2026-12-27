import Foundation
import IOKit
import IOKit.hid
import IOKit.hidsystem

struct ConnectedPointerDevice: Identifiable, Equatable, Hashable {
    let id: String
    let vendorID: Int
    let productID: Int
    let productName: String
    let serialNumber: String?
    let category: DeviceCategory

    var matcher: DeviceMatcher {
        DeviceMatcher(
            vendorID: vendorID,
            productID: productID,
            productName: productName,
            serialNumber: serialNumber,
            category: category
        )
    }

    var subtitle: String {
        let vid = String(format: "0x%04x", vendorID)
        let pid = String(format: "0x%04x", productID)
        return "\(category.displayName) · VID \(vid) · PID \(pid)"
    }
}

final class DeviceManager {
    static let shared = DeviceManager()

    private var hidManager: IOHIDManager?
    private(set) var devices: [ConnectedPointerDevice] = []
    var onDevicesChanged: (([ConnectedPointerDevice]) -> Void)?

    private var savedSystemMouseAcceleration: Double?
    private var savedSystemTrackpadAcceleration: Double?

    private init() {
        captureSystemDefaults()
    }

    func startMonitoring() {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [[String: Any]] = [
            [
                kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
                kIOHIDDeviceUsageKey: kHIDUsage_GD_Mouse
            ],
            [
                kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
                kIOHIDDeviceUsageKey: kHIDUsage_GD_Pointer
            ]
        ]
        IOHIDManagerSetDeviceMatchingMultiple(manager, matching as CFArray)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { ctx, _, _, _ in
            guard let ctx else { return }
            let mgr = Unmanaged<DeviceManager>.fromOpaque(ctx).takeUnretainedValue()
            DispatchQueue.main.async { mgr.refreshDevices() }
        }, context)

        IOHIDManagerRegisterDeviceRemovalCallback(manager, { ctx, _, _, _ in
            guard let ctx else { return }
            let mgr = Unmanaged<DeviceManager>.fromOpaque(ctx).takeUnretainedValue()
            DispatchQueue.main.async { mgr.refreshDevices() }
        }, context)

        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        self.hidManager = manager
        refreshDevices()
    }

    func stopMonitoring() {
        if let manager = hidManager {
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            hidManager = nil
        }
    }

    func refreshDevices() {
        guard let manager = hidManager,
              let cfSet = IOHIDManagerCopyDevices(manager) else {
            devices = []
            onDevicesChanged?([])
            return
        }

        let hidDevices = (cfSet as NSSet).allObjects as? [IOHIDDevice] ?? []
        var seen = Set<String>()
        var found: [ConnectedPointerDevice] = []

        for dev in hidDevices {
            let vendorID = (IOHIDDeviceGetProperty(dev, kIOHIDVendorIDKey as CFString) as? NSNumber)?.intValue ?? 0
            let productID = (IOHIDDeviceGetProperty(dev, kIOHIDProductIDKey as CFString) as? NSNumber)?.intValue ?? 0
            let rawName = (IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let productName = (rawName?.isEmpty == false) ? rawName! : "Pointer Device (\(String(format: "0x%x", productID)))"
            let serial = IOHIDDeviceGetProperty(dev, kIOHIDSerialNumberKey as CFString) as? String

            let lower = productName.lowercased()
            let category: DeviceCategory = (lower.contains("trackpad") || lower.contains("touchpad") || lower.contains("magic trackpad")) ? .trackpad : .mouse

            let key = "\(vendorID)-\(productID)-\(productName)-\(serial ?? "")"
            if seen.contains(key) { continue }
            seen.insert(key)

            found.append(ConnectedPointerDevice(
                id: key,
                vendorID: vendorID,
                productID: productID,
                productName: productName,
                serialNumber: serial,
                category: category
            ))
        }

        found.sort { lhs, rhs in
            if lhs.category != rhs.category {
                return lhs.category == .mouse
            }
            return lhs.productName.localizedCaseInsensitiveCompare(rhs.productName) == .orderedAscending
        }

        self.devices = found
        onDevicesChanged?(found)
    }

    // MARK: - Pointer Acceleration & Speed (IOKit HID System)

    private func captureSystemDefaults() {
        var acc: Double = 0.6875
        if readAcceleration(key: kIOHIDMouseAccelerationType, into: &acc) {
            savedSystemMouseAcceleration = acc
        }
        var tpAcc: Double = 0.6875
        if readAcceleration(key: kIOHIDTrackpadAccelerationType, into: &tpAcc) {
            savedSystemTrackpadAcceleration = tpAcc
        }
    }

    private func openHIDSystemConnect() -> io_connect_t {
        var connect: io_connect_t = 0
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        if service != 0 {
            IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connect)
            IOObjectRelease(service)
        }
        return connect
    }

    private func readAcceleration(key: String, into value: inout Double) -> Bool {
        let connect = openHIDSystemConnect()
        guard connect != 0 else { return false }
        defer { IOServiceClose(connect) }
        var current: Double = 0
        let status = IOHIDGetAccelerationWithKey(connect, key as CFString, &current)
        if status == KERN_SUCCESS {
            value = current
            return true
        }
        return false
    }

    func applyPointerConfig(_ config: PointerConfig, category: DeviceCategory = .mouse, protectTrackpad: Bool = true) {
        guard config.enabled else { return }
        if protectTrackpad && category == .trackpad { return }
        let connect = openHIDSystemConnect()
        guard connect != 0 else { return }
        defer { IOServiceClose(connect) }

        let key = (category == .trackpad) ? kIOHIDTrackpadAccelerationType : kIOHIDMouseAccelerationType
        if config.disableAcceleration {
            // Setting acceleration to -1.0 disables macOS pointer acceleration curve (LinearMouse technique)
            IOHIDSetAccelerationWithKey(connect, key as CFString, -1.0)
        } else {
            // Combine speed & acceleration into macOS HID scaling parameter
            let scaled = max(0.0, min(20.0, config.acceleration + (config.speed - 0.125) * 4.0))
            IOHIDSetAccelerationWithKey(connect, key as CFString, scaled)
        }
    }

    func revertPointerToSystemDefaults(category: DeviceCategory = .mouse) {
        let connect = openHIDSystemConnect()
        guard connect != 0 else { return }
        defer { IOServiceClose(connect) }

        let key = (category == .trackpad) ? kIOHIDTrackpadAccelerationType : kIOHIDMouseAccelerationType
        let fallback = (category == .trackpad) ? (savedSystemTrackpadAcceleration ?? 0.6875) : (savedSystemMouseAcceleration ?? 0.6875)
        IOHIDSetAccelerationWithKey(connect, key as CFString, fallback)
    }
}
