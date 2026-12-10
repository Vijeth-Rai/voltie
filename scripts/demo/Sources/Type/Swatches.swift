import AppKit

final class Swatches {
    let layer = CALayer.sized()
    private let dots: [CALayer]
    private let names: [CALayer]
    private let ring: CAShapeLayer
    private let enter: Double
    private let centers: [CGPoint]

    init(themes: [Theme], origin: CGPoint, enter: Double) {
        self.enter = enter
        let size: CGFloat = 34
        let gap: CGFloat = 18
        let y = Stage.frame.height - origin.y - size / 2
        centers = themes.indices.map { CGPoint(x: origin.x + size / 2 + CGFloat($0) * (size + gap), y: y) }
        dots = zip(themes, centers).map { theme, center in
            let dot = CAGradientLayer()
            dot.colors = theme.gradient.map(\.cgColor)
            dot.startPoint = CGPoint(x: 0, y: 0)
            dot.endPoint = CGPoint(x: 1, y: 1)
            dot.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            dot.cornerRadius = size / 2
            dot.borderWidth = 1
            dot.borderColor = RGBA(0xFFFFFF, alpha: 0.22).cgColor
            dot.position = center
            dot.shadowColor = theme.glow.cgColor
            dot.shadowRadius = 10
            dot.shadowOffset = .zero
            dot.shadowOpacity = 0
            return dot
        }
        ring = Layers.shape(Shapes.ring(center: .zero, radius: size / 2 + 7), stroke: RGBA(0xFFFFFF, alpha: 0.92), lineWidth: 2)
        ring.position = centers[0]
        names = themes.enumerated().map { index, theme in
            let text = TextImage(theme.name, font: Typeface.system(28, .semibold), color: RGBA(0xFFFFFF, alpha: 0.9), kern: 0.2, scale: Stage.supersample)
            let label = text.layer(scale: Stage.supersample)
            label.anchorPoint = CGPoint(x: 0, y: 0.5)
            label.position = CGPoint(x: origin.x - 1, y: y - size / 2 - 40)
            return label
        }
        dots.forEach { layer.addSublayer($0) }
        layer.addSublayer(ring)
        names.forEach { layer.addSublayer($0) }
    }

    func update(_ time: Double, active: Int, blend: Double) {
        for (index, dot) in dots.enumerated() {
            let shown = Curve.reveal(progress(time, from: enter + Double(index) * 0.03, over: 0.6))
            dot.opacity = Float(shown)
            let selected = index == active ? blend : index == active - 1 ? 1 - blend : 0
            let scale = (0.6 + 0.4 * shown) * (1 + 0.18 * selected)
            dot.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
            dot.shadowOpacity = Float(0.9 * selected)
        }
        let from = centers[max(active - 1, 0)]
        let to = centers[active]
        let move = Curve.settle(blend)
        ring.position = CGPoint(x: lerp(from.x, to.x, move), y: to.y)
        ring.opacity = Float(Curve.reveal(progress(time, from: enter + 0.25, over: 0.5)))
        let nameShown = Curve.reveal(progress(time, from: enter + 0.25, over: 0.5))
        for (index, name) in names.enumerated() {
            let weight = index == active ? blend : index == active - 1 ? 1 - blend : 0
            name.opacity = Float(weight * nameShown)
            name.isHidden = weight <= 0
        }
    }
}
