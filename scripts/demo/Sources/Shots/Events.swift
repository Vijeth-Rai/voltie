import AppKit

extension Storyboard {
    static func events() -> [Shot] {
        [plugIn(), unplug(), lowBattery(), chargeLimit()]
    }

    private static func caption(_ text: String, color: RGBA = white, at anchor: CGPoint = CGPoint(x: 140, y: 452), align: Headline.Align = .left, exit: Double? = nil) -> Headline {
        Headline(
            [text],
            font: Typeface.system(116, .semibold),
            color: color,
            kern: -3.6,
            leading: 120,
            anchor: anchor,
            align: align,
            timing: Headline.Timing(enter: 0.08, exit: exit, stagger: 0.07, length: 0.7, rise: 30, blur: 16),
            shadow: color.red > 0.5 ? 0.3 : 0
        )
    }

    private static func plugIn() -> Shot {
        let screen = Screen(wallpaper: .tide)
        let camera = Camera.push(from: .on(560, 400, zoom: 1.5), to: .on(575, 405, zoom: 1.62), over: 2.0)
        let fire = Fire(at: 0.04, event: .pluggedIn, style: Bolt.id, theme: .volt, level: 0.82, pan: 0.2)
        return DesktopShot(duration: 2.0, screen: screen, camera: camera, fires: [fire], battery: (0.82, false), titles: [
            DesktopShot.Title(headline: caption("Plug in."), scrim: Scrim.edge(left: true, width: 1000, strength: 0.35)),
        ])
    }

    private static func unplug() -> Shot {
        let screen = Screen(wallpaper: .daylight)
        let camera = Camera.push(from: .on(1060, 600, zoom: 1.66), to: .on(1070, 610, zoom: 1.75), over: 2.0)
        let fire = Fire(at: 0.04, event: .unplugged, style: Card.id, theme: .graphite, level: 0.82, pan: 0.35)
        return DesktopShot(duration: 2.0, screen: screen, camera: camera, fires: [fire], battery: (0.82, true), titles: [
            DesktopShot.Title(headline: caption("Unplug.", color: RGBA(0x16161A), at: CGPoint(x: 140, y: 560))),
        ])
    }

    private static func lowBattery() -> Shot {
        let screen = Screen(wallpaper: .prism, windows: [
            Screen.Window(kind: .notes, frame: CGRect(x: 820, y: 150, width: 470, height: 360), seed: 9),
            Screen.Window(kind: .editor, frame: CGRect(x: 150, y: 120, width: 620, height: 400), seed: 6),
        ], dock: false)
        let camera = Camera.push(from: .full, to: .on(720, 380, zoom: 1.06), over: 2.1)
        let fire = Fire(at: 0.04, event: .lowBattery, style: Halo.id, theme: .ember, level: 0.2)
        let headline = caption("Low battery.", at: CGPoint(x: 960, y: 150), align: .center)
        let scrim = Scrim.radial(center: CGPoint(x: 960, y: 220), size: CGSize(width: 1600, height: 520), strength: 0.4)
        return DesktopShot(duration: 2.1, screen: screen, camera: camera, fires: [fire], battery: (0.21, false), titles: [
            DesktopShot.Title(headline: headline, scrim: scrim),
        ])
    }

    private static func chargeLimit() -> Shot {
        let screen = Screen(wallpaper: .abyss)
        let camera = Camera.push(from: .on(575, 405, zoom: 1.66), to: .on(585, 405, zoom: 1.78), over: 2.4)
        let fire = Fire(at: 0.04, event: .chargeLimit, style: Orbit.id, theme: .mint, level: 0.8, pan: 0.2)
        return DesktopShot(duration: 2.4, screen: screen, camera: camera, fires: [fire], battery: (0.79, true), titles: [
            DesktopShot.Title(headline: caption("Hit your limit."), scrim: Scrim.edge(left: true, width: 1050, strength: 0.3)),
        ])
    }
}
