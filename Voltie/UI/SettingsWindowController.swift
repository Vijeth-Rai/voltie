import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let onClose: () -> Void

    init(app: AppController, onClose: @escaping () -> Void) {
        self.onClose = onClose
        let actions = AppActions(
            preview: { [weak app] event, style, theme in app?.preview(event, style: style, theme: theme) },
            playSound: { [weak app] url in app?.playSound(url) },
            playSounds: { [weak app] urls in app?.playSounds(urls) }
        )
        let root = SettingsView()
            .environmentObject(app.store)
            .environment(\.appActions, actions)
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 940, height: 780),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        super.init()
        window.title = "Voltie"
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: root)
        window.setContentSize(NSSize(width: 940, height: 780))
        window.center()
        window.delegate = self
    }

    func show() {
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window.contentViewController = nil
        onClose()
    }
}

struct AppActions {
    var preview: (PowerEvent, String?, UUID?) -> Void = { _, _, _ in }
    var playSound: (URL) -> Void = { _ in }
    var playSounds: ([URL]) -> Void = { _ in }

    func preview(_ event: PowerEvent, style: String? = nil, theme: UUID? = nil) {
        preview(event, style, theme)
    }
}

private struct AppActionsKey: EnvironmentKey {
    static let defaultValue = AppActions()
}

extension EnvironmentValues {
    var appActions: AppActions {
        get { self[AppActionsKey.self] }
        set { self[AppActionsKey.self] = newValue }
    }
}
