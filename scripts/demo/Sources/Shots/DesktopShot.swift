import QuartzCore

final class DesktopShot: Shot {
    struct Power {
        var at: Double
        var level: Double
        var charging: Bool
    }

    let duration: Double
    let layer = CALayer.sized()
    let cues: [Cue]
    private let screen: Screen
    private let camera: Camera
    private let power: [Power]
    private let parts: [Animated]

    init(duration: Double, screen: Screen, camera: Camera = Camera(still: .full), clips: [OverlayClip] = [], power: [Power], marks: [Marker] = [], captions: [Caption], extras: [Animated] = []) {
        self.duration = duration
        self.screen = screen
        self.camera = camera
        self.power = power.sorted { $0.at < $1.at }
        cues = clips.compactMap(\.fire.cue)
        parts = clips + marks + captions + extras
        layer.masksToBounds = true
        clips.forEach { screen.overlays.addSublayer($0.layer) }
        marks.forEach { screen.marks.addSublayer($0.layer) }
        screen.layer.anchorPoint = .zero
        layer.addSublayer(screen.layer)
        captions.forEach { layer.addSublayer($0.layer) }
    }

    func update(_ time: Double) {
        Camera.apply(camera.framing(at: time), to: screen.layer)
        if let state = power.last(where: { $0.at <= time }) ?? power.first {
            screen.menuBar.setBattery(level: state.level, charging: state.charging)
        }
        parts.forEach { $0.update(time) }
    }
}
