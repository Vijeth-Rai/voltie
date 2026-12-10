import Foundation
import IOKit.ps

struct PowerSnapshot: Equatable {
    var onAC: Bool
    var level: Int
    var hasBattery: Bool

    var fraction: Double { Double(level) / 100 }
}

final class PowerMonitor {
    private let handler: (PowerSnapshot) -> Void
    private var source: CFRunLoopSource?

    init(handler: @escaping (PowerSnapshot) -> Void) {
        self.handler = handler
        let context = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue().notify()
        }, context)?.takeRetainedValue()
        if let source {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        }
        notify()
    }

    deinit {
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode)
        }
    }

    static func current() -> PowerSnapshot {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return PowerSnapshot(onAC: true, level: 100, hasBattery: false)
        }
        let providing = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let onAC = providing == kIOPSACPowerValue
        let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        let battery = sources.lazy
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

    private func notify() {
        handler(Self.current())
    }
}
