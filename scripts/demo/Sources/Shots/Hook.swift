import AppKit

extension Storyboard {
    static func hook() -> Shot {
        let screen = Screen(wallpaper: .nocturne, windows: [
            Screen.Window(kind: .editor, frame: CGRect(x: 96, y: 96, width: 620, height: 392), seed: 4),
        ])
        let camera = Camera([
            (0, .on(720, 660, zoom: 2.75), .linear),
            (2.1, .on(720, 650, zoom: 2.55), .drift),
            (3.3, .full, .glide),
        ])
        let fire = Fire(at: -0.25, event: .pluggedIn, style: NotchPop.id, theme: .ocean, level: 0.82)
        let headline = Headline(
            ["Your Mac deserves", "a better charging moment."],
            font: Typeface.system(86, .semibold),
            color: white,
            kern: -2.4,
            leading: 96,
            anchor: CGPoint(x: 960, y: 600),
            align: .center,
            timing: Headline.Timing(enter: 0.12, exit: 2.05)
        )
        let scrim = Scrim.radial(center: CGPoint(x: 960, y: 690), size: CGSize(width: 1700, height: 640), strength: 0.4)
        return DesktopShot(duration: 3.4, screen: screen, camera: camera, fires: [fire], battery: (0.82, false), titles: [
            DesktopShot.Title(headline: headline, scrim: scrim),
        ])
    }
}
