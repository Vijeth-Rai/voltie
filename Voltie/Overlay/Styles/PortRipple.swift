import AppKit

struct PortRipple: OverlayStyle {
    static let id = "portRipple"
    let name = "Port Ripple"
    let symbol = "dot.radiowaves.left.and.right"
    let positions: [Position] = [.left, .right, .top, .bottom, .topLeft, .topRight, .bottomLeft, .bottomRight]
    let defaults = StyleConfig(duration: 2.4, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .left)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let edge = context.settings.position == .center ? Position.left : context.settings.position
        let origin = edge.point(in: context.bounds)
        let radius = 380 * scale
        let count = 3 + Int((context.intensity * 4).rounded())
        let period = 1.7
        let inward = context.event == .unplugged

        let field = Layers.container(context.bounds).added(to: root)
        field.run(timeline.fade)

        let coreRadius = 120 * scale
        let core = CAGradientLayer()
        core.type = .radial
        core.colors = [context.theme.glow.opacity(0.85).cgColor, context.theme.glow.opacity(0).cgColor]
        core.startPoint = CGPoint(x: 0.5, y: 0.5)
        core.endPoint = CGPoint(x: 1, y: 1)
        core.bounds = CGRect(x: 0, y: 0, width: coreRadius * 2, height: coreRadius * 2)
        core.position = origin
        field.addSublayer(core)
        let breathe = CABasicAnimation(keyPath: "transform.scale")
        breathe.fromValue = 0.8
        breathe.toValue = 1.15
        breathe.duration = period / 2
        breathe.autoreverses = true
        breathe.repeatCount = .infinity
        breathe.timingFunction = .smooth
        core.run(breathe)

        for index in 0..<count {
            let ring = Layers.shape(
                Shapes.ring(center: .zero, radius: radius),
                stroke: context.theme.color(at: Double(index) / Double(max(count - 1, 1))),
                lineWidth: (3 + CGFloat(context.intensity) * 4) * scale
            )
            ring.position = origin
            ring.opacity = 0
            ring.glow(context.theme, intensity: context.intensity, boost: 0.7)
            field.addSublayer(ring)

            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = inward ? 1.0 : 0.03
            grow.toValue = inward ? 0.03 : 1.0
            grow.timingFunction = inward ? .smooth : .settle
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = inward ? [0.0, 0.9, 0.0] : [0.0, 1.0, 0.0]
            fade.keyTimes = inward ? [0, 0.7, 1] : [0, 0.12, 1]
            let wave = CAAnimationGroup()
            wave.animations = [grow, fade]
            wave.duration = period
            wave.repeatCount = .infinity
            wave.timeOffset = period * Double(index) / Double(count)
            ring.run(wave)
        }

        let badge = Layers.badge(context, size: CGFloat(context.text.size) * scale, background: true)
        let direction = CGPoint(x: -edge.unit.x, y: -edge.unit.y)
        let length = max(hypot(direction.x, direction.y), 1)
        let reach = 150 * scale + max(badge.bounds.width, badge.bounds.height) / 2
        var center = CGPoint(x: origin.x + direction.x / length * reach, y: origin.y + direction.y / length * reach)
        let margin = CGSize(width: badge.bounds.width / 2 + 12, height: badge.bounds.height / 2 + context.menuBarHeight + 12)
        center.x = min(max(center.x, margin.width), context.bounds.maxX - margin.width)
        center.y = min(max(center.y, margin.height), context.bounds.maxY - margin.height)
        badge.position = center
        field.addSublayer(badge)
        badge.run(timeline.keyframes("transform.scale", [
            (0, 0.6), (timeline.intro, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.92),
        ], easing: .snappy))
    }
}
