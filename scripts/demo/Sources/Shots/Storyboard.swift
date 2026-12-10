import AppKit

enum Storyboard {
    static let white = RGBA(0xFFFFFF)
    static let overlap = 0.7
    static let entrance = 0.55
    static let lead = 0.8
    static let breathe = 1.0

    static func film() -> Film {
        let shots = beats()
        let film = Film(shots, opening: (0.8, 0.9), overlap: overlap)
        let chords: [[Double]] = [
            [110.0, 164.81, 196.0, 246.94, 261.63],
            [65.41, 98.0, 164.81, 246.94, 293.66],
            [82.41, 123.47, 185.0, 207.65, 246.94],
            [73.42, 98.0, 146.83, 220.0, 246.94],
            [98.0, 130.81, 196.0, 246.94, 329.63],
            [73.42, 110.0, 174.61, 261.63, 329.63],
            [87.31, 130.81, 220.0, 329.63, 392.0],
        ]
        film.pad = Pad(chords: zip(shots, chords).map { shot, notes in
            Pad.Chord(start: max(film.start(of: shot) - 0.4, 0), notes: notes)
        }, level: 0.03, fade: 1.6)
        return film
    }

    static func beats() -> [Shot] {
        let thresholds = Config.defaults.thresholds
        return [
            painPoint(),
            moment(["Voltie makes it obvious."], .pluggedIn, level: 0.46, before: (0.46, false), screen: home()),
            moment(["Unplugged? You’ll know."], .unplugged, level: 0.72, before: (0.72, true), screen: home()),
            moment(["Running low? A heads-up at \(thresholds.low)%."], .lowBattery, level: Double(thresholds.low) / 100, before: (Double(thresholds.low + 1) / 100, false), screen: studio()),
            moment(["Charge limit at \(thresholds.limit)%?", "See the moment it’s reached."], .chargeLimit, level: Double(thresholds.limit) / 100, before: (Double(thresholds.limit - 1) / 100, true), screen: studio()),
            call(),
            EndCard(),
        ]
    }

    private static func home(voltie: Bool = true) -> Screen {
        Screen(wallpaper: .nocturne, windows: [
            Screen.Window(kind: .editor, frame: CGRect(x: 80, y: 230, width: 560, height: 420), seed: 4),
            Screen.Window(kind: .notes, frame: CGRect(x: 830, y: 205, width: 440, height: 260), seed: 9),
        ], voltie: voltie)
    }

    private static func studio() -> Screen {
        Screen(wallpaper: .abyss, windows: [
            Screen.Window(kind: .notes, frame: CGRect(x: 120, y: 290, width: 430, height: 330), seed: 3),
            Screen.Window(kind: .editor, frame: CGRect(x: 820, y: 240, width: 520, height: 420), seed: 6),
        ])
    }

    private static func painPoint() -> Shot {
        let screen = home(voltie: false)
        let battery = screen.menuBar.batteryFrame
        let plug = 5.6
        let duration = plug + 2.0 + breathe + overlap
        let camera = Camera([
            (0, .full, .linear),
            (3.2, .full, .linear),
            (5.2, .on(battery.midX, battery.midY, zoom: 2.4), .glide),
        ])
        return DesktopShot(
            duration: duration,
            screen: screen,
            camera: camera,
            power: [DesktopShot.Power(at: 0, level: 0.46, charging: false), DesktopShot.Power(at: plug, level: 0.46, charging: true)],
            marks: [Marker(around: battery, at: plug + 0.25)],
            captions: [
                Caption(["You plug in your MacBook."], enter: -1.2, exit: 3.8),
                Caption(["…and all you get is this."], enter: plug - lead, exit: duration - overlap - 0.6),
            ]
        )
    }

    private static func moment(_ lines: [String], _ event: PowerEvent, level: Double, before: (level: Double, charging: Bool), screen: Screen) -> Shot {
        let fire = Fire(at: entrance + lead, event: event, level: level)
        let clip = OverlayClip(fire)
        let duration = clip.end + breathe + overlap
        return DesktopShot(
            duration: duration,
            screen: screen,
            clips: [clip],
            power: [DesktopShot.Power(at: 0, level: before.level, charging: before.charging), DesktopShot.Power(at: fire.at, level: level, charging: event.isCharging)],
            captions: [Caption(lines, enter: entrance, exit: duration - overlap - 0.6)]
        )
    }

    private static func call() -> Shot {
        let screen = Screen(wallpaper: .graphite, menus: false)
        let window = CallWindow(frame: CGRect(x: 456, y: 340, width: 800, height: 420), speakers: [(0, 1), (2.9, 3)])
        screen.apps.addSublayer(window.layer)
        let plug = entrance + lead
        let duration = plug + 3.0 + breathe + overlap
        let camera = Camera.push(from: .on(Stage.screen.width, 500, zoom: 1.2), to: .on(Stage.screen.width, 500, zoom: 1.26), over: duration)
        return DesktopShot(
            duration: duration,
            screen: screen,
            camera: camera,
            power: [DesktopShot.Power(at: 0, level: 0.35, charging: false), DesktopShot.Power(at: plug, level: 0.35, charging: true)],
            marks: [Marker(around: screen.menuBar.batteryFrame, at: plug + 0.25)],
            captions: [Caption(["Silent during calls and screen shares."], enter: entrance, exit: duration - overlap - 0.6)],
            extras: [window]
        )
    }
}
