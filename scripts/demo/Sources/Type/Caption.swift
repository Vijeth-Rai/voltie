import AppKit

final class Caption: Animated {
    let layer = CALayer.sized()
    let enter: Double
    let exit: Double
    private let headline: Headline
    private let scrim: CAGradientLayer

    init(_ lines: [String], enter: Double, exit: Double) {
        self.enter = enter
        self.exit = exit
        let leading: CGFloat = 80
        let top = 905 - CGFloat(lines.count) * leading
        headline = Headline(
            lines,
            font: Typeface.system(66, .semibold),
            color: Storyboard.white,
            kern: -1.5,
            leading: leading,
            anchor: CGPoint(x: 960, y: top),
            align: .center,
            timing: Headline.Timing(enter: enter, exit: exit, stagger: 0.06, length: 1.0, rise: 18, blur: 12),
            shadow: 0.4
        )
        let height = CGFloat(lines.count) * leading
        scrim = Scrim.radial(center: CGPoint(x: 960, y: top + height / 2), size: CGSize(width: 1700, height: height + 420), strength: 0.36)
        layer.addSublayer(scrim)
        layer.addSublayer(headline.layer)
    }

    func update(_ time: Double) {
        headline.update(time)
        scrim.opacity = Float(headline.presence(at: time))
    }
}
