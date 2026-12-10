import AppKit

enum Displays {
    static func screens(for config: DisplayConfig) -> [NSScreen] {
        let screens = NSScreen.screens
        let primary = Array(screens.prefix(1))
        switch config.mode {
        case .main:
            return primary
        case .all:
            return screens
        case .selected:
            let picked = screens.filter { config.selected.contains($0.uuid) }
            return picked.isEmpty ? primary : picked
        }
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    var uuid: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
            return String(displayID)
        }
        return CFUUIDCreateString(nil, uuid) as String
    }

    var notchRect: CGRect? {
        guard safeAreaInsets.top > 0, let left = auxiliaryTopLeftArea, let right = auxiliaryTopRightArea else { return nil }
        let height = safeAreaInsets.top
        return CGRect(
            x: left.width,
            y: frame.height - height,
            width: frame.width - left.width - right.width,
            height: height
        )
    }

    var menuBarHeight: CGFloat {
        max(safeAreaInsets.top, frame.maxY - visibleFrame.maxY)
    }
}
