import Foundation
import ServiceManagement

enum LaunchAtLogin {
    private static let offeredKey = "launchAtLoginOffered"

    static func enableOnFirstInstall() {
        let defaults = UserDefaults.standard
        let path = Bundle.main.bundlePath
        let installed = path.hasPrefix("/Applications/") || path.hasPrefix(NSHomeDirectory() + "/Applications/")
        guard installed, !defaults.bool(forKey: offeredKey) else { return }
        defaults.set(true, forKey: offeredKey)
        try? set(true)
    }

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func set(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
