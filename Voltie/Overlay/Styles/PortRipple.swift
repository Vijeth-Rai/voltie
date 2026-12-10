import AppKit

struct PortRipple: OverlayStyle {
    static let id = "portRipple"
    let name = "Port Ripple"
    let symbol = "dot.radiowaves.left.and.right"
    let positions: [Position] = [.left, .right, .top, .bottom, .topLeft, .topRight, .bottomLeft, .bottomRight]
    let defaults = StyleConfig(duration: 2.4, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .left)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let scale = CGFloat(settings.size)
        let origin = edge(settings).point(in: CGRect(origin: .zero, size: geometry.size))
        let size = CGSize(width: 1000 * scale, height: 640 * scale)
        return CGRect(x: origin.x - size.width / 2, y: origin.y - size.height / 2, width: size.width, height: size.height)
    }

    private func edge(_ settings: StyleConfig) -> Position {
        settings.position == .center ? .left : settings.position
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let edge = edge(context.settings)
        let origin = edge.point(in: context.bounds)
        let inward = context.event == .unplugged
        let radius = 420 * scale
        let count = 3 + Int((context.intensity * 3).rounded())
        let period = 1.9
        let reveal = timeline.intro * 0.35
        let fill = (reveal + 0.05)...(timeline.intro + 0.65)

        let field = Layers.container(context.bounds).added(to: root)
        field.run(timeline.fade)

        let core = Layers.radial(context.theme.glow, radius: 170 * scale, strength: 0.75 + context.intensity * 0.25)
        core.position = origin
        field.addSublayer(core)
        let breathe = CABasicAnimation(keyPath: "transform.scale")
        breathe.fromValue = 0.82
        breathe.toValue = 1.12
        breathe.duration = period / 2
        breathe.autoreverses = true
        breathe.repeatCount = .infinity
        breathe.timingFunction = .smooth
        core.run(breathe)

        if edge.unit.x == 0 || edge.unit.y == 0 {
            let vertical = edge.unit.x != 0
            let length = 460 * scale
            let thickness = 3 * scale
            let seam = CAGradientLayer()
            seam.colors = [context.theme.glow.opacity(0).cgColor, context.theme.color(at: 1).cgColor, context.theme.glow.opacity(0).cgColor]
            seam.startPoint = vertical ? CGPoint(x: 0.5, y: 0) : CGPoint(x: 0, y: 0.5)
            seam.endPoint = vertical ? CGPoint(x: 0.5, y: 1) : CGPoint(x: 1, y: 0.5)
            seam.bounds = CGRect(x: 0, y: 0, width: vertical ? thickness : length, height: vertical ? length : thickness)
            seam.position = origin
            seam.glow(context.theme, intensity: context.intensity)
            field.addSublayer(seam)
            seam.run(timeline.keyframes(vertical ? "transform.scale.y" : "transform.scale.x", [(0, 0.1), (timeline.intro, 1.0), (timeline.total, 1.0)], easing: .settle))
        }

        for index in 0..<count {
            let ring = Layers.shape(
                Shapes.ring(center: .zero, radius: radius),
                stroke: context.theme.color(at: Double(index) / Double(max(count - 1, 1))),
                lineWidth: (2.5 + CGFloat(context.intensity) * 3) * scale
            )
            ring.position = origin
            ring.opacity = 0
            ring.glow(context.theme, intensity: context.intensity, boost: 0.6)
            field.addSublayer(ring)

            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = inward ? 1.0 : 0.04
            grow.toValue = inward ? 0.04 : 1.0
            grow.timingFunction = inward ? .accelerate : .settle
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = inward ? [0.0, 0.9, 0.0] : [0.0, 1.0, 0.0]
            fade.keyTimes = inward ? [0, 0.6, 1] : [0, 0.08, 1]
            let wave = CAAnimationGroup()
            wave.animations = [grow, fade]
            wave.duration = period
            wave.repeatCount = .infinity
            wave.beginTime = period * Double(index) / Double(count)
            ring.run(timeline.group([wave]))
        }

        let badge = Layers.badge(context, size: context.textSize, window: fill)
        let direction = CGPoint(x: -edge.unit.x, y: -edge.unit.y)
        let length = max(hypot(direction.x, direction.y), 1)
        let reach = 170 * scale + max(badge.layer.bounds.width, badge.layer.bounds.height) / 2
        var center = CGPoint(x: origin.x + direction.x / length * reach, y: origin.y + direction.y / length * reach)
        let margin = CGSize(width: badge.layer.bounds.width / 2 + 16, height: badge.layer.bounds.height / 2 + context.menuBarHeight + 16)
        center.x = min(max(center.x, margin.width), context.bounds.maxX - margin.width)
        center.y = min(max(center.y, margin.height), context.bounds.maxY - margin.height)
        badge.layer.position = center
        field.addSublayer(badge.layer)
        Motion.reveal(badge.layer, timeline, at: reveal)

        if context.event == .lowBattery {
            Motion.pulse(badge.battery.fill, timeline, from: fill.upperBound, count: 3, low: 0.3)
        }
    }
}
