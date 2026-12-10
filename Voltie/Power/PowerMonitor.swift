import Foundation
import IOKit
import IOKit.ps
import notify

struct PowerSnapshot: Equatable {
    var onAC: Bool
    var level: Int
    var hasBattery: Bool

    var fraction: Double { Double(level) / 100 }
}

final class PowerMonitor {
    private let handler: (PowerSnapshot) -> Void
    private var source: CFRunLoopSource?
    private var port: IONotificationPortRef?
    private var battery: io_service_t = 0
    private var interest: io_object_t = 0
    private var token: Int32 = NOTIFY_TOKEN_INVALID
    private var pending: DispatchWorkItem?
    private let activity = ProcessInfo.processInfo.beginActivity(
        options: .userInitiatedAllowingIdleSystemSleep,
        reason: "React to power changes without delay"
    )

    init(handler: @escaping (PowerSnapshot) -> Void) {
        self.handler = handler
        let context = Unmanaged.passUnretained(self).toOpaque()

        battery = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        if battery != 0, let port = IONotificationPortCreate(kIOMainPortDefault) {
            self.port = port
            IONotificationPortSetDispatchQueue(port, .main)
            IOServiceAddInterestNotification(port, battery, kIOGeneralInterest, { context, _, _, _ in
                guard let context else { return }
                Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue().schedule()
            }, context, &interest)
        }

        notify_register_dispatch(kIOPSNotifyPowerSource, &token, .main) { [weak self] _ in
            self?.schedule()
        }

        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue().schedule()
        }, context)?.takeRetainedValue()
        if let source {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        }

        handler(read())
    }

    deinit {
        pending?.cancel()
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) }
        if token != NOTIFY_TOKEN_INVALID { notify_cancel(token) }
        if interest != 0 { IOObjectRelease(interest) }
        if battery != 0 { IOObjectRelease(battery) }
        if let port { IONotificationPortDestroy(port) }
        ProcessInfo.processInfo.endActivity(activity)
    }

    static func current() -> PowerSnapshot {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        defer { if service != 0 { IOObjectRelease(service) } }
        return registry(service) ?? sources()
    }

    private func schedule() {
        pending?.cancel()
        let task = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.handler(self.read())
        }
        pending = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: task)
    }

    private func read() -> PowerSnapshot {
        Self.registry(battery) ?? Self.sources()
    }

    private static func registry(_ service: io_service_t) -> PowerSnapshot? {
        guard service != 0 else { return nil }
        func value<T>(_ key: String) -> T? {
            IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? T
        }
        guard let external: Bool = value("ExternalConnected"),
              let current: Int = value("CurrentCapacity"),
              let maximum: Int = value("MaxCapacity"),
              maximum > 0
        else { return nil }
        let level = Int((Double(current) / Double(maximum) * 100).rounded())
        return PowerSnapshot(onAC: external, level: min(max(level, 0), 100), hasBattery: true)
    }

    private static func sources() -> PowerSnapshot {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return PowerSnapshot(onAC: true, level: 100, hasBattery: false)
        }
        let providing = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let onAC = providing == kIOPSACPowerValue
        let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        let battery = list.lazy
            .compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
            .first { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }
        guard let battery,
              let current = battery[kIOPSCurrentCapacityKey] as? Int,
              let maximum = battery[kIOPSMaxCapacityKey] as? Int,
              maximum > 0
        else {
            return PowerSnapshot(onAC: onAC, level: 100, hasBattery: false)
        }
        let level = Int((Double(current) / Double(maximum) * 100).rounded())
        return PowerSnapshot(onAC: onAC, level: min(max(level, 0), 100), hasBattery: true)
    }
}
