import AppKit

@main
enum VoltieApp {
    @MainActor private static let controller = AppController()

    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.delegate = controller
        app.run()
    }
}
