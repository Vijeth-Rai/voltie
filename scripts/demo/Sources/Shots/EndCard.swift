import AppKit

final class EndCard: Shot {
    let duration = 7.4
    let layer = CALayer.sized()
    let cues = [Cue(time: 0.3, sound: "bloom", gain: 0.75)]
    private let icon = CALayer()
    private let iconHolder = CALayer()
    private let glow: CAGradientLayer
    private let headlines: [Headline]
    private let content = CALayer.sized()

    init() {
        layer.backgroundColor = RGBA(0x020305).cgColor
        let backdrop = CALayer.sized()
        backdrop.contents = WallpaperLibrary.image(.night)
        backdrop.contentsGravity = .resizeAspectFill
        backdrop.opacity = 0.7
        layer.addSublayer(backdrop)

        glow = Layers.radial(Theme.ocean.glow, radius: 520, strength: 0.32)
        glow.position = CGPoint(x: 960, y: 700)
        layer.addSublayer(glow)
        layer.addSublayer(content)

        let image = NSImage(contentsOf: Assets.icon)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        icon.contents = image
        icon.bounds = CGRect(x: 0, y: 0, width: 210, height: 210)
        icon.position = CGPoint(x: 180, y: 180)
        icon.shadowColor = Theme.ocean.glow.cgColor
        icon.shadowRadius = 36
        icon.shadowOpacity = 0.45
        icon.shadowOffset = .zero
        iconHolder.bounds = CGRect(x: 0, y: 0, width: 360, height: 360)
        iconHolder.position = CGPoint(x: 960, y: Stage.frame.height - 250)
        iconHolder.backgroundColor = CGColor(gray: 0, alpha: 0.002)
        iconHolder.addSublayer(icon)
        content.addSublayer(iconHolder)

        let white = Storyboard.white
        headlines = [
            Headline(["Voltie"], font: Typeface.system(132, .bold), color: white, kern: -4.2, leading: 132, anchor: CGPoint(x: 960, y: 372), align: .center,
                     timing: Headline.Timing(enter: 0.5, length: 1.1, rise: 26, blur: 16), shadow: 0),
            Headline(["Charging animations for your Mac"], font: Typeface.system(46, .medium), color: white.opacity(0.88), kern: -0.6, leading: 54, anchor: CGPoint(x: 960, y: 548), align: .center,
                     timing: Headline.Timing(enter: 0.8, stagger: 0.04, length: 1.0, rise: 16, blur: 10), shadow: 0),
            Headline(["Free & open source"], font: Typeface.system(34, .regular), color: white.opacity(0.66), kern: -0.2, leading: 42, anchor: CGPoint(x: 960, y: 664), align: .center,
                     timing: Headline.Timing(enter: 1.05, stagger: 0.04, length: 1.0, rise: 14, blur: 10), shadow: 0),
            Headline(["github.com/Vijeth-Rai/voltie"], font: Typeface.system(34, .medium), color: RGBA(0x8EDCFF), kern: -0.2, leading: 42, anchor: CGPoint(x: 960, y: 714), align: .center,
                     timing: Headline.Timing(enter: 1.2, length: 1.0, rise: 14, blur: 10), shadow: 0),
            Headline(["Lives in your menu bar  ·  ~0% CPU"], font: Typeface.system(24, .regular), color: white.opacity(0.48), kern: 0.4, leading: 30, anchor: CGPoint(x: 960, y: 834), align: .center,
                     timing: Headline.Timing(enter: 1.45, stagger: 0.03, length: 1.0, rise: 10, blur: 8), shadow: 0),
        ]
        headlines.forEach { content.addSublayer($0.layer) }
    }

    func update(_ time: Double) {
        let shown = Curve.reveal(progress(time, from: 0.3, over: 1.2))
        let fade = min(progress(time, from: 0.3, over: 0.45), 1)
        let scale = 0.84 + 0.16 * shown
        iconHolder.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        iconHolder.opacity = Float(fade)
        iconHolder.setBlur(18 * (1 - shown))
        glow.opacity = Float(Curve.drift(progress(time, from: 0, over: 1.6)))
        headlines.forEach { $0.update(time) }
        let out = Curve.drift(progress(time, from: duration - 0.8, over: 0.8))
        content.opacity = Float(1 - out)
        let push = 1 + 0.025 * Curve.drift(progress(time, from: 0, over: duration))
        content.setAffineTransform(CGAffineTransform(translationX: Stage.frame.width / 2 * (1 - push), y: Stage.frame.height / 2 * (1 - push)).scaledBy(x: push, y: push))
        layer.opacity = Float(1 - out * 0.6)
    }
}
