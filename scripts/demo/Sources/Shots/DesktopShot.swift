import QuartzCore

final class DesktopShot: Shot {
    struct Title {
        var headline: Headline
        var scrim: CALayer? = nil
    }

    let duration: Double
    let layer = CALayer.sized()
    let cues: [Cue]
    private let screen: Screen
    private let camera: Camera
    private let clips: [OverlayClip]
    private let fires: [Fire]
    private let battery: (level: Double, charging: Bool)
    private let titles: [Title]

    init(duration: Double, screen: Screen, camera: Camera, fires: [Fire], battery: (Double, Bool), titles: [Title] = [], shade: CALayer? = nil) {
        self.duration = duration
        self.screen = screen
        self.camera = camera
        self.fires = fires
        self.battery = battery
        self.titles = titles
        layer.masksToBounds = true
        let zoom = camera.maxZoom
        clips = fires.map { OverlayClip($0.request, at: $0.at, entry: $0.entry, zoom: zoom) }
        clips.forEach { screen.overlays.addSublayer($0.layer) }
        cues = fires.compactMap(\.cue)
        screen.layer.anchorPoint = .zero
        layer.addSublayer(screen.layer)
        if let shade { layer.addSublayer(shade) }
        for title in titles {
            if let scrim = title.scrim { layer.addSublayer(scrim) }
            layer.addSublayer(title.headline.layer)
        }
    }

    func update(_ time: Double) {
        Camera.apply(camera.framing(at: time), to: screen.layer)
        clips.forEach { $0.update(time) }
        let current = fires.last { $0.at <= time }
        screen.menuBar.setBattery(level: current?.level ?? battery.level, charging: current?.event.isCharging ?? battery.charging)
        for title in titles {
            title.headline.update(time)
            title.scrim?.opacity = Float(title.headline.presence(at: time))
        }
    }
}
