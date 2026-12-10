import AppKit

enum QuietMode {
    private static let sharingBundles: Set<String> = [
        "com.apple.screensharing.agent",
        "us.zoom.CptHost",
    ]

    static func isActive(_ config: QuietConfig, at date: Date = Date()) -> Bool {
        (config.scheduled && isScheduled(config, at: date))
            || (config.fullScreen && isFullScreenActive())
            || (config.screenSharing && isScreenSharing())
            || (config.calls && isOnCall())
    }

    static func isScheduled(_ config: QuietConfig, at date: Date) -> Bool {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let now = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        if config.start <= config.end {
            return now >= config.start && now < config.end
        }
        return now >= config.start || now < config.end
    }

    static func isFullScreenActive() -> Bool {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        let screenSizes = NSScreen.screens.map(\.frame.size)
        return windows.contains { window in
            guard (window[kCGWindowOwnerPID as String] as? pid_t) == pid,
                  (window[kCGWindowLayer as String] as? Int) == 0,
                  let raw = window[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: raw as CFDictionary)
            else { return false }
            return screenSizes.contains(bounds.size)
        }
    }

    static func isScreenSharing() -> Bool {
        ScreenCapture.isActive || NSWorkspace.shared.runningApplications.contains { app in
            app.bundleIdentifier.map(sharingBundles.contains) ?? false
        }
    }

    static func isOnCall() -> Bool {
        Microphone.isInUse || Camera.isInUse
    }
}
