import AppKit

@MainActor
final class AppController: NSObject, NSApplicationDelegate {
    let store = ConfigStore()
    private let overlay = OverlayController()
    private let player = SoundPlayer()
    private var detector = EventDetector()
    private var monitor: PowerMonitor?
    private var statusMenu: StatusMenu?
    private var settingsWindow: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusMenu = StatusMenu(app: self)
        monitor = PowerMonitor { [weak self] snapshot in
            self?.process(snapshot)
        }
        LaunchAtLogin.enableOnFirstInstall()
        runLaunchPreview()
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.flush()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    func openSettings() {
        if settingsWindow == nil {
            settingsWindow = SettingsWindowController(app: self) { [weak self] in
                self?.settingsWindow = nil
            }
        }
        settingsWindow?.show()
    }

    func preview(_ event: PowerEvent, style: String? = nil, theme: UUID? = nil) {
        let level = store.config.previewLevel(for: event, current: PowerMonitor.current().level)
        present(event, level: level, style: style, theme: theme)
    }

    func playSound(_ url: URL) {
        player.play(url, volume: store.config.audio.volume)
    }

    func playSounds(_ urls: [URL]) {
        player.play(urls, volume: store.config.audio.volume)
    }

    private func process(_ snapshot: PowerSnapshot) {
        let config = store.config
        let events = detector.process(snapshot, thresholds: config.thresholds).filter { config[event: $0].enabled }
        guard let event = events.last, !QuietMode.isActive(config.quiet) else { return }
        present(event, level: snapshot.fraction, style: nil, theme: nil)
    }

    private func present(_ event: PowerEvent, level: Double, style: String?, theme: UUID?) {
        let config = store.config
        overlay.present(config.request(for: event, level: level, style: style, theme: theme), on: Displays.screens(for: config.displays))
        if !config.audio.muted, let url = config.soundURL(config[event: event].sound) {
            player.play(url, volume: config.audio.volume)
        }
    }

    private func runLaunchPreview() {
        let defaults = UserDefaults.standard
        guard let name = defaults.string(forKey: "previewEvent"), let event = PowerEvent(rawValue: name) else { return }
        preview(event, style: defaults.string(forKey: "previewStyle"))
    }
}
