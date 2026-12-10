import AppKit

struct Bolt: OverlayStyle {
    static let id = "bolt"
    let name = "Bolt"
    let symbol = "bolt.fill"
    let positions: [Position] = Position.allCases
    let defaults = StyleConfig(duration: 2.2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .center)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let point = center(settings, bounds: CGRect(origin: .zero, size: geometry.size), menuBarHeight: geometry.menuBarHeight)
        let half = 250 * CGFloat(settings.size)
        return CGRect(x: point.x - half, y: point.y - half, width: half * 2, height: half * 2)
    }

    private func center(_ settings: StyleConfig, bounds: CGRect, menuBarHeight: CGFloat) -> CGPoint {
        settings.position.point(in: bounds, inset: 170 * CGFloat(settings.size) + menuBarHeight)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let point = center(context.settings, bounds: context.bounds, menuBarHeight: context.menuBarHeight)
        let size = CGSize(width: 92 * scale, height: 136 * scale)
        let trace = (timeline.intro * 0.2)...(timeline.intro * 0.2 + 0.5)
        let charge = trace.upperBound...(trace.upperBound + 0.75)
        let powered = context.event != .unplugged

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.keyframes("opacity", [(0, 0.0), (0.15, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.0)]))

        group.addSublayer(Layers.veil(at: point, size: CGSize(width: 560 * scale, height: 520 * scale), strength: 0.6))

        let aura = Layers.radial(context.theme.glow, radius: 210 * scale, strength: 0.42 + 0.25 * context.intensity)
        aura.position = CGPoint(x: point.x, y: point.y + 20 * scale)
        group.addSublayer(aura)
        let auraFrames: [(Double, Any)] = powered
            ? [(0, 0.0), (trace.upperBound, 0.35), (charge.upperBound, 1.0), (charge.upperBound + 0.5, 0.75), (timeline.total, 0.75)]
            : [(0, 0.0), (trace.upperBound, 0.9), (charge.upperBound + 0.3, 0.9), (charge.upperBound + 0.9, 0.25), (timeline.total, 0.25)]
        aura.run(timeline.keyframes("opacity", auraFrames))
        aura.run(timeline.keyframes("transform.scale", [(0, 0.7), (charge.upperBound, 1.0), (charge.upperBound + 0.35, 1.12), (charge.upperBound + 0.9, 1.0), (timeline.total, 1.0)], easing: .smooth))

        let frame = CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2 + 26 * scale, width: size.width, height: size.height)
        let local = CGRect(origin: .zero, size: size)
        let path = Shapes.bolt(in: local)
        let holder = Layers.container(frame).added(to: group)
        holder.glow(context.theme, intensity: context.intensity, boost: 0.9)

        let outline = Layers.shape(path, stroke: context.theme.color(at: 1).mix(RGBA(0xFFFFFF), 0.25), lineWidth: 2.2 * scale)
        outline.frame = local
        outline.strokeEnd = 1
        holder.addSublayer(outline)
        outline.run(timeline.keyframes("strokeEnd", [(0, 0.0), (trace.lowerBound, 0.0), (trace.upperBound, 1.0), (timeline.total, 1.0)], easing: .smooth))

        let head = Layers.dot(radius: 3.4 * scale, color: RGBA(0xFFFFFF))
        head.opacity = 0
        head.glow(context.theme, intensity: 1, boost: 0.6)
        holder.addSublayer(head)
        head.run(Motion.follow(path, window: trace, timeline))
        head.run(timeline.keyframes("opacity", [(0, 0.0), (trace.lowerBound, 0.0), (trace.lowerBound + 0.05, 1.0), (trace.upperBound, 1.0), (trace.upperBound + 0.2, 0.0), (timeline.total, 0.0)]))

        let tank = CALayer()
        tank.anchorPoint = CGPoint(x: 0.5, y: 0)
        tank.position = CGPoint(x: size.width / 2, y: 0)
        let filled = size.height * CGFloat(max(context.level, 0.04))
        tank.bounds = CGRect(x: 0, y: 0, width: size.width, height: filled)
        tank.masksToBounds = true
        holder.addSublayer(tank)
        let energy = Layers.gradient(context.theme, frame: local, vertical: true)
        let shape = Layers.shape(path, fill: RGBA(0xFFFFFF))
        shape.frame = local
        energy.mask = shape
        tank.addSublayer(energy)
        let start = powered ? 0.0 : Double(filled)
        tank.run(timeline.keyframes("bounds.size.height", [(0, start), (charge.lowerBound, start), (charge.upperBound, Double(filled)), (timeline.total, Double(filled))], easing: .settle))

        let sheen = CAGradientLayer()
        sheen.colors = [RGBA(0xFFFFFF, alpha: 0).cgColor, RGBA(0xFFFFFF, alpha: 0.6).cgColor, RGBA(0xFFFFFF, alpha: 0).cgColor]
        sheen.startPoint = CGPoint(x: 0, y: 0.5)
        sheen.endPoint = CGPoint(x: 1, y: 0.5)
        sheen.bounds = CGRect(x: 0, y: 0, width: size.width * 0.45, height: size.height * 1.6)
        sheen.setAffineTransform(CGAffineTransform(rotationAngle: -0.45))
        sheen.position = CGPoint(x: -size.width * 0.4, y: size.height / 2)
        let sheenMask = Layers.shape(path, fill: RGBA(0xFFFFFF))
        sheenMask.frame = local
        let sheenHolder = Layers.container(local).added(to: holder)
        sheenHolder.mask = sheenMask
        sheenHolder.addSublayer(sheen)
        let sweepStart = charge.upperBound + 0.1
        sheen.run(timeline.keyframes("position.x", [(0, Double(-size.width * 0.4)), (sweepStart, Double(-size.width * 0.4)), (sweepStart + 0.7, Double(size.width * 1.4)), (timeline.total, Double(size.width * 1.4))], easing: .smooth))

        if powered {
            let wave = Layers.shape(Shapes.ring(center: .zero, radius: 70 * scale), stroke: context.theme.color(at: 1), lineWidth: 1.5 * scale)
            wave.position = CGPoint(x: frame.midX, y: frame.midY)
            wave.opacity = 0
            wave.glow(context.theme, intensity: context.intensity, boost: 0.5)
            group.addSublayer(wave)
            wave.run(timeline.keyframes("transform.scale", [(0, 0.6), (charge.upperBound - 0.05, 0.6), (charge.upperBound + 0.9, 2.1), (timeline.total, 2.1)], easing: .settle))
            wave.run(timeline.keyframes("opacity", [(0, 0.0), (charge.upperBound - 0.06, 0.0), (charge.upperBound, 0.7), (charge.upperBound + 0.9, 0.0), (timeline.total, 0.0)]))
        } else {
            holder.run(timeline.keyframes("opacity", [(0, 1.0), (charge.upperBound + 0.3, 1.0), (charge.upperBound + 0.45, 0.55), (charge.upperBound + 0.55, 0.9), (charge.upperBound + 0.9, 0.45), (timeline.total, 0.45)]))
        }
        if context.event == .lowBattery {
            Motion.pulse(tank, timeline, from: charge.upperBound, count: 3, low: 0.35)
        }

        let stack = Layers.stack(context, size: context.textSize * 1.05, window: charge)
        stack.position = CGPoint(x: point.x, y: frame.minY - 26 * scale - stack.bounds.height / 2)
        group.addSublayer(stack)
        Motion.reveal(stack, timeline, at: trace.upperBound - 0.1)
    }
}
