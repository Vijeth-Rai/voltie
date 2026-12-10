import AppKit

struct Orbit: OverlayStyle {
    static let id = "orbit"
    let name = "Orbit"
    let symbol = "atom"
    let positions: [Position] = Position.allCases
    let defaults = StyleConfig(duration: 2.2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .center)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let radius = 66 * scale
        let lineWidth = 7 * scale
        let center = context.settings.position.point(in: context.bounds, inset: radius + 60 * scale + context.menuBarHeight)
        let settled = min(timeline.intro + 0.9, timeline.holdEnd)
        let top = Double.pi / 2
        let sweep = -2 * Double.pi * max(context.level, 0.01)

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.fade)
        group.run(timeline.keyframes("transform.scale", [(0, 0.96), (timeline.intro, 1.0), (timeline.total, 1.0)]))

        let disc = Layers.dot(radius: radius + 36 * scale, color: context.theme.background)
        disc.position = center
        disc.glow(context.theme, intensity: context.intensity, boost: 0.5)
        group.addSublayer(disc)

        group.addSublayer(Layers.shape(Shapes.ring(center: center, radius: radius), stroke: context.text.color.opacity(0.1), lineWidth: lineWidth))

        let side = (radius + lineWidth) * 2
        let arcFrame = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
        let arcHolder = Layers.container(context.bounds).added(to: group)
        arcHolder.glow(context.theme, intensity: context.intensity)
        let arcFill = Layers.gradient(context.theme, frame: arcFrame, type: .conic)
        arcFill.startPoint = CGPoint(x: 0.5, y: 0.5)
        arcFill.endPoint = CGPoint(x: 0.5, y: 1)
        let arcShape = Layers.shape(
            Shapes.arc(center: CGPoint(x: side / 2, y: side / 2), radius: radius, from: top, sweep: sweep),
            stroke: RGBA(0xFFFFFF),
            lineWidth: lineWidth
        )
        arcShape.frame = CGRect(origin: .zero, size: arcFrame.size)
        arcFill.mask = arcShape
        arcHolder.addSublayer(arcFill)
        arcShape.run(timeline.keyframes("strokeEnd", [(0, 0.0), (settled - 0.3, 0.0), (settled + 0.25, 1.0), (timeline.total, 1.0)], easing: .settle))
        arcHolder.run(timeline.keyframes("opacity", [(0, 0.0), (settled - 0.3, 0.0), (settled, 1.0), (timeline.total, 1.0)]))

        let particles = 6 + Int((context.intensity * 18).rounded())
        for index in 0..<particles {
            let progress = (Double(index) + 0.5) / Double(particles)
            let start = top + 2 * Double.pi * Double(index) / Double(particles)
            let target = top + sweep * progress
            let delta = (start - target).truncatingRemainder(dividingBy: 2 * .pi)
            let travel = -(4 * Double.pi + (delta < 0 ? delta + 2 * .pi : delta))

            let dot = Layers.dot(radius: 3.6 * scale, color: context.theme.color(at: progress))
            dot.position = Shapes.point(center, radius, target)
            dot.glow(context.theme, intensity: context.intensity, boost: 0.6)
            group.addSublayer(dot)

            let move = CAKeyframeAnimation(keyPath: "position")
            move.path = Shapes.arc(center: center, radius: radius, from: start, sweep: travel)
            move.calculationMode = .paced
            move.duration = settled
            move.timingFunction = .settle
            move.fillMode = .both
            move.isRemovedOnCompletion = false
            dot.run(move)
            dot.run(timeline.keyframes("opacity", [(0, 0.0), (0.2, 1.0), (settled, 1.0), (settled + 0.35, 0.0), (timeline.total, 0.0)]))
        }

        let textSize = CGFloat(context.text.size) * scale
        var stack: [CATextLayer] = []
        if context.text.showPercent {
            stack.append(Layers.text(context.percent, context.text, size: textSize * 1.25))
        }
        if context.text.showLabel, !context.label.isEmpty {
            stack.append(Layers.text(context.label, context.text, size: textSize * 0.48, weight: .medium, alpha: 0.7))
        }
        var y = center.y + stack.map(\.bounds.height).reduce(0, +) / 2
        for layer in stack {
            layer.bounds.size.width = min(layer.bounds.width, radius * 1.7)
            layer.truncationMode = .end
            layer.position = CGPoint(x: center.x, y: y - layer.bounds.height / 2)
            y -= layer.bounds.height
            group.addSublayer(layer)
        }
    }
}
