import AppKit

final class EndCard: Shot {
    let duration = 4.0
    let layer = CALayer.sized()
    let cues = [Cue(time: 0.12, sound: "bloom", gain: 0.9)]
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
        icon.bounds = CGRect(x: 0, y: 0, width: 230, height: 230)
        icon.position = CGPoint(x: 180, y: 180)
        icon.shadowColor = Theme.ocean.glow.cgColor
        icon.shadowRadius = 36
        icon.shadowOpacity = 0.45
        icon.shadowOffset = .zero
        iconHolder.bounds = CGRect(x: 0, y: 0, width: 360, height: 360)
        iconHolder.position = CGPoint(x: 960, y: Stage.frame.height - 300)
        iconHolder.backgroundColor = CGColor(gray: 0, alpha: 0.002)
        iconHolder.addSublayer(icon)
        content.addSublayer(iconHolder)

        let white = Storyboard.white
        headlines = [
            Headline(["Voltie"], font: Typeface.system(140, .bold), color: white, kern: -4.6, leading: 140, anchor: CGPoint(x: 960, y: 420), align: .center,
                     timing: Headline.Timing(enter: 0.38, length: 0.9, rise: 30, blur: 18), shadow: 0),
            Headline(["Free & open source"], font: Typeface.system(42, .medium), color: white.opacity(0.8), kern: -0.4, leading: 50, anchor: CGPoint(x: 960, y: 614), align: .center,
                     timing: Headline.Timing(enter: 0.62, stagger: 0.04, length: 0.8, rise: 16, blur: 10), shadow: 0),
            Headline(["github.com/Vijeth-Rai/voltie"], font: Typeface.system(36, .medium), color: RGBA(0x8EDCFF), kern: -0.2, leading: 44, anchor: CGPoint(x: 960, y: 680), align: .center,
                     timing: Headline.Timing(enter: 0.78, length: 0.8, rise: 16, blur: 10), shadow: 0),
            Headline(["Native Swift  ·  ~0% CPU idle  ·  macOS 13+"], font: Typeface.system(24, .regular), color: white.opacity(0.5), kern: 0.6, leading: 30, anchor: CGPoint(x: 960, y: 790), align: .center,
                     timing: Headline.Timing(enter: 0.98, stagger: 0.025, length: 0.8, rise: 10, blur: 8), shadow: 0),
        ]
        headlines.forEach { content.addSublayer($0.layer) }
    }

    func update(_ time: Double) {
        let shown = Curve.reveal(progress(time, from: 0.1, over: 1.0))
        let fade = min(progress(time, from: 0.1, over: 0.35), 1)
        let scale = 0.84 + 0.16 * shown
        iconHolder.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        iconHolder.opacity = Float(fade)
        iconHolder.setBlur(18 * (1 - shown))
        glow.opacity = Float(Curve.drift(progress(time, from: 0, over: 1.6)))
        headlines.forEach { $0.update(time) }
        let out = Curve.drift(progress(time, from: duration - 0.55, over: 0.55))
        content.opacity = Float(1 - out)
        let push = 1 + 0.035 * Curve.drift(progress(time, from: 0, over: duration))
        content.setAffineTransform(CGAffineTransform(translationX: Stage.frame.width / 2 * (1 - push), y: Stage.frame.height / 2 * (1 - push)).scaledBy(x: push, y: push))
        layer.opacity = Float(1 - out * 0.6)
    }
}
