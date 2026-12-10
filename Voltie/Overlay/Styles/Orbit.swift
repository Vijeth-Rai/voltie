import AppKit

struct Orbit: OverlayStyle {
    static let id = "orbit"
    let name = "Orbit"
    let symbol = "atom"
    let positions: [Position] = Position.allCases
    let defaults = StyleConfig(duration: 2.2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .center)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let scale = CGFloat(settings.size)
        let center = center(settings, bounds: CGRect(origin: .zero, size: geometry.size), menuBarHeight: geometry.menuBarHeight)
        let half = 230 * scale
        return CGRect(x: center.x - half, y: center.y - half, width: half * 2, height: half * 2)
    }

    private func center(_ settings: StyleConfig, bounds: CGRect, menuBarHeight: CGFloat) -> CGPoint {
        settings.position.point(in: bounds, inset: 126 * CGFloat(settings.size) + menuBarHeight)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let radius = 62 * scale
        let lineWidth = 6.5 * scale
        let center = center(context.settings, bounds: context.bounds, menuBarHeight: context.menuBarHeight)
        let top = Double.pi / 2
        let sweep = -2 * Double.pi * max(context.level, 0.01)
        let settled = min(timeline.intro + 0.85, timeline.holdEnd)
        let draw = max(settled - 0.35, 0)...(settled + 0.4)

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.keyframes("opacity", [(0, 0.0), (0.18, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.0)]))

        let disc = Layers.dot(radius: radius + 34 * scale, color: context.theme.background)
        disc.position = center
        disc.borderWidth = max(1, scale * 0.75)
        disc.borderColor = context.theme.color(at: 0.6).opacity(0.18).cgColor
        disc.glow(context.theme, intensity: context.intensity, boost: 0.55)
        group.addSublayer(disc)
        disc.run(Motion.spring("transform.scale", from: 0.6, to: 1.0, timeline, damping: 16, stiffness: 220))

        let track = Layers.shape(Shapes.ring(center: center, radius: radius), stroke: context.text.color.opacity(0.08), lineWidth: lineWidth)
        group.addSublayer(track)

        let side = (radius + lineWidth) * 2
        let arcFrame = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
        let arcPath = Shapes.arc(center: CGPoint(x: side / 2, y: side / 2), radius: radius, from: top, sweep: sweep)
        let arcHolder = Layers.container(context.bounds).added(to: group)
        arcHolder.glow(context.theme, intensity: context.intensity)
        let arcFill = Layers.gradient(context.theme, frame: arcFrame, type: .conic)
        let colors = context.theme.gradient.isEmpty ? [context.theme.glow, context.theme.glow] : context.theme.gradient
        arcFill.colors = colors.reversed().map(\.cgColor)
        arcFill.locations = colors.indices.map { NSNumber(value: 1 - context.level + context.level * Double($0) / Double(max(colors.count - 1, 1))) }
        arcFill.startPoint = CGPoint(x: 0.5, y: 0.5)
        arcFill.endPoint = CGPoint(x: 0.5, y: 1)
        let arcShape = Layers.shape(arcPath, stroke: RGBA(0xFFFFFF), lineWidth: lineWidth)
        arcShape.frame = CGRect(origin: .zero, size: arcFrame.size)
        arcFill.mask = arcShape
        arcHolder.addSublayer(arcFill)
        arcShape.run(timeline.keyframes("strokeEnd", [(0, 0.0), (draw.lowerBound, 0.0), (draw.upperBound, 1.0), (timeline.total, 1.0)], easing: .settle))

        let head = Layers.dot(radius: lineWidth * 0.75, color: RGBA(0xFFFFFF).mix(context.theme.color(at: 1), 0.35))
        head.position = Shapes.point(center, radius, top + sweep)
        head.glow(context.theme, intensity: 1, boost: 0.8)
        head.opacity = 0
        group.addSublayer(head)
        var headPath = CGAffineTransform(translationX: arcFrame.minX, y: arcFrame.minY)
        if let moved = arcPath.copy(using: &headPath) {
            head.run(Motion.follow(moved, window: draw, timeline))
        }
        head.run(timeline.keyframes("opacity", [(0, 0.0), (draw.lowerBound, 0.0), (draw.lowerBound + 0.08, 1.0), (draw.upperBound + 0.15, 1.0), (draw.upperBound + 0.55, 0.0), (timeline.total, 0.0)]))

        let burst = Layers.shape(Shapes.ring(center: .zero, radius: radius), stroke: context.theme.color(at: 1), lineWidth: 2 * scale)
        burst.position = center
        burst.opacity = 0
        burst.glow(context.theme, intensity: context.intensity, boost: 0.6)
        group.addSublayer(burst)
        burst.run(timeline.keyframes("transform.scale", [(0, 1.0), (draw.upperBound, 1.0), (draw.upperBound + 0.7, 1.45), (timeline.total, 1.45)], easing: .settle))
        burst.run(timeline.keyframes("opacity", [(0, 0.0), (draw.upperBound - 0.01, 0.0), (draw.upperBound, 0.7), (draw.upperBound + 0.7, 0.0), (timeline.total, 0.0)]))

        let particles = 6 + Int((context.intensity * 12).rounded())
        let trail = 3 + Int((context.intensity * 4).rounded())
        for index in 0..<particles {
            let progress = (Double(index) + 0.5) / Double(particles)
            let start = top + 2 * Double.pi * Double(index) / Double(particles)
            let target = top + sweep * progress
            let delta = (start - target).truncatingRemainder(dividingBy: 2 * .pi)
            let travel = -(4 * Double.pi + (delta < 0 ? delta + 2 * .pi : delta))

            let comet = CAReplicatorLayer()
            comet.frame = context.bounds
            comet.instanceCount = trail
            comet.instanceDelay = 0.03
            comet.instanceAlphaOffset = -0.85 / Float(trail)
            group.addSublayer(comet)

            let dot = Layers.dot(radius: 3.2 * scale, color: context.theme.color(at: progress))
            dot.position = Shapes.point(center, radius, target)
            dot.glow(context.theme, intensity: context.intensity, boost: 0.5)
            comet.addSublayer(dot)
            dot.run(Motion.follow(Shapes.arc(center: center, radius: radius, from: start, sweep: travel), window: 0...settled, timeline))
            dot.run(timeline.keyframes("opacity", [(0, 0.0), (0.2, 1.0), (settled - 0.1, 1.0), (settled + 0.3, 0.0), (timeline.total, 0.0)]))
        }

        var stack: [CALayer] = []
        if context.text.showPercent {
            stack.append(Layers.counter(context, size: context.textSize * 1.2, window: draw))
        }
        if context.showsLabel {
            let label = Layers.text(context.label, context.text, size: context.textSize * 0.48, weight: .medium, alpha: 0.7)
            label.bounds.size.width = min(label.bounds.width, radius * 1.7)
            stack.append(label)
        }
        var y = center.y + stack.map(\.bounds.height).reduce(0, +) / 2
        for (index, layer) in stack.enumerated() {
            layer.position = CGPoint(x: center.x, y: y - layer.bounds.height / 2)
            y -= layer.bounds.height
            group.addSublayer(layer)
            Motion.reveal(layer, timeline, at: timeline.intro * 0.45 + Double(index) * 0.06)
        }
    }
}
