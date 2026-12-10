import AppKit

extension Storyboard {
    struct Reel {
        let style: String
        let theme: Theme
        let event: PowerEvent
        let wallpaper: Wallpaper
        let framing: Framing
        let sound: String
        var entry = 0.0
        var position: Position?
        var level = 0.82
        var dock = true
        var drift = CGPoint.zero
        var push: CGFloat = 1.04
    }

    static let cut = 0.8

    static let reels: [Reel] = [
        Reel(style: NotchPop.id, theme: .neon, event: .pluggedIn, wallpaper: .tide, framing: .on(720, 700, zoom: 2.35), sound: "spark", entry: 0.25),
        Reel(style: Card.id, theme: .rose, event: .chargeLimit, wallpaper: .daylight, framing: .on(1080, 620, zoom: 1.68), sound: "dew", entry: 0.35, level: 0.8),
        Reel(style: Numeral.id, theme: .glacier, event: .pluggedIn, wallpaper: .abyss, framing: .on(720, 405, zoom: 1.4), sound: "glass", entry: 0.1),
        Reel(style: Orbit.id, theme: .dusk, event: .pluggedIn, wallpaper: .graphite, framing: .on(720, 405, zoom: 1.6), sound: "lumen", entry: 0.95),
        Reel(style: Cells.id, theme: .volt, event: .pluggedIn, wallpaper: .nocturne, framing: .on(720, 405, zoom: 1.45), sound: "pulse", entry: 0.3),
        Reel(style: Bolt.id, theme: .solar, event: .pluggedIn, wallpaper: .lagoon, framing: .on(720, 420, zoom: 1.4), sound: "hum", entry: 0.45),
        Reel(style: Halo.id, theme: .graphite, event: .pluggedIn, wallpaper: .sorbet, framing: .full, sound: "bloom", entry: 0.6, dock: false, push: 1),
        Reel(style: Aurora.id, theme: .mint, event: .pluggedIn, wallpaper: .night, framing: .full, sound: "drift", entry: 0.45),
        Reel(style: PortRipple.id, theme: .ember, event: .pluggedIn, wallpaper: .prism, framing: .on(1000, 405, zoom: 1.2), sound: "halt", entry: 0.2, position: .right),
        Reel(style: Sweep.id, theme: .ocean, event: .pluggedIn, wallpaper: .sorbet, framing: .on(420, 150, zoom: 2.0), sound: "crest", entry: 0.3, dock: false, drift: CGPoint(x: 580, y: 0)),
    ]

    static func montage() -> [Shot] {
        reels.enumerated().map { index, reel in
            let screen = Screen(wallpaper: reel.wallpaper, dock: reel.dock)
            var end = reel.framing
            end.zoom *= reel.push
            end.center.x += reel.drift.x
            end.center.y += reel.drift.y
            let camera = Camera([(0, reel.framing, .linear), (cut, end, reel.drift == .zero ? .drift : .settle)])
            let fire = Fire(at: 0, event: reel.event, style: reel.style, theme: reel.theme, level: reel.level, entry: reel.entry, sound: reel.sound, gain: 0.72, position: reel.position)
            let light = reel.wallpaper.isLight
            let name = Styles.style(reel.style).name
            let shade = light ? nil : Scrim.radial(center: CGPoint(x: 260, y: 940), size: CGSize(width: 900, height: 420), strength: 0.32)
            let titles = StyleLabel.make(name: name, index: index + 1, total: reels.count, color: light ? RGBA(0x16161A) : white).map {
                DesktopShot.Title(headline: $0)
            }
            return DesktopShot(duration: cut, screen: screen, camera: camera, fires: [fire], battery: (reel.level, reel.event.isCharging), titles: titles, shade: shade)
        }
    }
}
