import QuartzCore

final class Marker: Animated {
    let layer: CALayer
    private let start: Double

    init(around frame: CGRect, at start: Double) {
        self.start = start
        layer = Layers.container(frame.insetBy(dx: -8, dy: -5))
        let bounds = layer.bounds.insetBy(dx: 1, dy: 1)
        let ring = Layers.shape(CGPath(roundedRect: bounds, cornerWidth: bounds.height / 2, cornerHeight: bounds.height / 2, transform: nil), stroke: RGBA(0xFFFFFF, alpha: 0.9), lineWidth: 1.3)
        ring.frame = layer.bounds
        ring.shadowColor = RGBA(0xFFFFFF).cgColor
        ring.shadowOpacity = 0.6
        ring.shadowRadius = 4
        ring.shadowOffset = .zero
        layer.addSublayer(ring)
        layer.applyContentsScale(Stage.chromeScale)
        layer.opacity = 0
    }

    func update(_ time: Double) {
        let shown = Curve.reveal(progress(time, from: start, over: 0.9))
        layer.opacity = Float(min(progress(time, from: start, over: 0.3), 1))
        let scale = 1.5 - 0.5 * shown
        layer.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
    }
}
