import AppKit

final class ThemesShot: Shot {
    let duration = 3.6
    let layer = CALayer.sized()
    let cues = [Cue(time: 0.04, sound: "lumen", gain: 0.85, pan: 0.2)]
    private let screen = Screen(wallpaper: .graphite)
    private let camera = Camera.push(from: .on(560, 400, zoom: 1.55), to: .on(570, 405, zoom: 1.63), over: 3.6)
    private let clips: [OverlayClip]
    private let headlines: [Headline]
    private let swatches: Swatches
    private let firstSwap = 1.05
    private let step = 0.25

    init() {
        clips = Theme.presets.map { theme in
            let fire = Fire(at: 0.04, event: .pluggedIn, style: Cells.id, theme: theme, level: 0.9, hold: 4)
            return OverlayClip(fire.request, at: fire.at, zoom: 1.63)
        }
        headlines = [
            Headline(
                ["10 themes."],
                font: Typeface.system(116, .semibold),
                color: Storyboard.white,
                kern: -3.6,
                leading: 120,
                anchor: CGPoint(x: 140, y: 300),
                timing: Headline.Timing(enter: 0.08, stagger: 0.07, length: 0.7, rise: 30, blur: 16)
            ),
            Headline(
                ["Every color, sound, size", "and position is yours."],
                font: Typeface.system(42, .medium),
                color: Storyboard.white.opacity(0.74),
                kern: -0.6,
                leading: 54,
                anchor: CGPoint(x: 144, y: 450),
                timing: Headline.Timing(enter: 0.32, stagger: 0.03, length: 0.7, rise: 18, blur: 10)
            ),
        ]
        swatches = Swatches(themes: Theme.presets, origin: CGPoint(x: 146, y: 640), enter: 0.55)
        clips.forEach { screen.overlays.addSublayer($0.layer) }
        screen.layer.anchorPoint = .zero
        layer.addSublayer(screen.layer)
        layer.addSublayer(Scrim.edge(left: true, width: 1050, strength: 0.42))
        headlines.forEach { layer.addSublayer($0.layer) }
        layer.addSublayer(swatches.layer)
    }

    private func swapTime(_ index: Int) -> Double {
        firstSwap + Double(index - 1) * step
    }

    private func active(at time: Double) -> (index: Int, blend: Double) {
        let begun = (1..<clips.count).last { time >= swapTime($0) - 0.06 } ?? 0
        guard begun > 0 else { return (0, 1) }
        return (begun, min((time - swapTime(begun) + 0.06) / 0.12, 1))
    }

    func update(_ time: Double) {
        Camera.apply(camera.framing(at: time), to: screen.layer)
        screen.menuBar.setBattery(level: 0.9, charging: true)
        let state = active(at: time)
        for (index, clip) in clips.enumerated() {
            clip.update(time)
            let opacity: Double
            if index == state.index {
                opacity = Curve.drift(state.blend)
            } else if index == state.index - 1 {
                opacity = 1
            } else {
                opacity = 0
            }
            clip.layer.opacity = Float(opacity)
            if opacity <= 0 { clip.layer.isHidden = true }
        }
        headlines.forEach { $0.update(time) }
        swatches.update(time, active: state.index, blend: state.blend)
        layer.opacity = Float(1 - Curve.drift(progress(time, from: duration - 0.28, over: 0.28)))
    }
}
