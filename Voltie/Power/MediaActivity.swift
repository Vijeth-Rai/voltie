import Foundation
import CoreAudio
import CoreMediaIO

enum ScreenCapture {
    private typealias Probe = @convention(c) () -> Bool

    private static let symbols: [String] = ["SLSIsScreenWatcherPresent", "CGSIsScreenWatcherPresent"]

    private static let probe: Probe? = symbols
        .lazy
        .compactMap { dlsym(UnsafeMutableRawPointer(bitPattern: -2), $0) }
        .first
        .map { unsafeBitCast($0, to: Probe.self) }

    static var isActive: Bool {
        probe?() ?? false
    }
}

enum Microphone {
    static var isInUse: Bool {
        if #available(macOS 14.2, *) {
            return objects(kAudioHardwarePropertyProcessObjectList).contains { flag($0, kAudioProcessPropertyIsRunningInput) }
        }
        return objects(kAudioHardwarePropertyDevices).contains { hasInput($0) && flag($0, kAudioDevicePropertyDeviceIsRunningSomewhere) }
    }

    private static func address(_ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func objects(_ selector: AudioObjectPropertySelector) -> [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var target = address(selector)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &target, 0, nil, &size) == noErr, size > 0 else { return [] }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &target, 0, nil, &size, &list) == noErr else { return [] }
        return list
    }

    private static func flag(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> Bool {
        var target = address(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(object, &target, 0, nil, &size, &value) == noErr && value != 0
    }

    private static func hasInput(_ device: AudioObjectID) -> Bool {
        var target = address(kAudioDevicePropertyStreams, scope: kAudioDevicePropertyScopeInput)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &target, 0, nil, &size) == noErr && size > 0
    }
}

enum Camera {
    static var isInUse: Bool {
        devices.contains { device in
            var target = address(kCMIODevicePropertyDeviceIsRunningSomewhere)
            var value: UInt32 = 0
            var used: UInt32 = 0
            let size = UInt32(MemoryLayout<UInt32>.size)
            return CMIOObjectGetPropertyData(device, &target, 0, nil, size, &used, &value) == noErr && value != 0
        }
    }

    private static var devices: [CMIOObjectID] {
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var target = address(kCMIOHardwarePropertyDevices)
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(system, &target, 0, nil, &size) == noErr, size > 0 else { return [] }
        var list = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(system, &target, 0, nil, size, &used, &list) == noErr else { return [] }
        return list
    }

    private static func address(_ selector: some BinaryInteger) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(selector),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
    }
}
