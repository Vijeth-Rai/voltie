import AppKit

struct Aurora: OverlayStyle {
    static let id = "aurora"
    let name = "Aurora"
    let symbol = "wand.and.stars"
    let positions: [Position] = [.top, .bottom]
    let defaults = StyleConfig(duration: 3, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .top)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let bounds = context.bounds
        let atTop = context.settings.position != .bottom
        let edge = atTop ? bounds.maxY : bounds.minY
        let depth = (230 + 120 * CGFloat(context.intensity)) * scale
        let inward: CGFloat = atTop ? -1 : 1
        let rise = (timeline.intro * 0.3)...(timeline.intro + 0.9)

        let group = Layers.container(bounds).added(to: root)
        group.run(timeline.keyframes("opacity", [(0, 0.0), (timeline.intro * 1.3, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.0)], easing: .smooth))

        let sky = Layers.container(bounds).added(to: group)
        sky.run(timeline.keyframes("transform.translation.y", [(0, Double(-inward * depth * 0.35)), (rise.upperBound, 0.0), (timeline.total, 0.0)], easing: .settle))

        var random = SeededRandom(seed: 23)
        let curtains = 6 + Int((context.intensity * 3).rounded())
        for index in 0..<curtains {
            let along = Double(index) / Double(max(curtains - 1, 1))
            let width = bounds.width * CGFloat(random.next(0.32...0.5))
            let height = depth * CGFloat(random.next(1.7...2.2))
            let x = bounds.width * CGFloat(along) + CGFloat(random.next(-60...60)) * scale
            let curtain = CAGradientLayer()
            curtain.type = .radial
            let color = context.theme.color(at: along)
            curtain.colors = [color.opacity(0.8).cgColor, color.opacity(0.3).cgColor, color.opacity(0).cgColor]
            curtain.locations = [0, 0.5, 1]
            curtain.startPoint = CGPoint(x: 0.5, y: 0.5)
            curtain.endPoint = CGPoint(x: 1, y: 1)
            curtain.bounds = CGRect(x: 0, y: 0, width: width, height: height)
            curtain.position = CGPoint(x: x, y: edge)
            sky.addSublayer(curtain)
            curtain.run(loop("position.x", from: Double(x) - random.next(40...90) * Double(scale), to: Double(x) + random.next(40...90) * Double(scale), duration: random.next(3.5...6), offset: random.next(0...3)))
            curtain.run(loop("transform.scale.y", from: 0.78, to: 1.12, duration: random.next(2.6...4.2), offset: random.next(0...2)))
            curtain.run(loop("opacity", from: 0.6, to: 1.0, duration: random.next(2...3.4), offset: random.next(0...2)))
        }

        let rim = CAGradientLayer()
        rim.colors = [context.theme.color(at: 0).opacity(0).cgColor, context.theme.color(at: 0.25).cgColor, context.theme.color(at: 0.75).cgColor, context.theme.color(at: 1).opacity(0).cgColor]
        rim.startPoint = CGPoint(x: 0, y: 0.5)
        rim.endPoint = CGPoint(x: 1, y: 0.5)
        rim.bounds = CGRect(x: 0, y: 0, width: bounds.width, height: 2 * scale)
        rim.position = CGPoint(x: bounds.midX, y: edge + inward * scale)
        rim.glow(context.theme, intensity: context.intensity, boost: 0.8)
        group.addSublayer(rim)
        rim.run(timeline.keyframes("transform.scale.x", [(0, 0.0), (rise.upperBound, 1.0), (timeline.total, 1.0)], easing: .settle))

        let badge = Layers.badge(context, size: context.textSize, window: rise, glass: true)
        let offset = depth * 0.4 + badge.layer.bounds.height / 2
        badge.layer.position = CGPoint(x: bounds.midX, y: atTop ? edge - context.menuBarHeight - offset : edge + offset + 70 * scale)
        let shade = Layers.veil(at: badge.layer.position, size: CGSize(width: badge.layer.bounds.width * 2.4, height: badge.layer.bounds.height * 3), strength: 0.32)
        group.addSublayer(shade)
        shade.run(timeline.keyframes("opacity", [(0, 0.0), (rise.lowerBound + 0.25, 0.0), (rise.lowerBound + 0.6, 1.0), (timeline.total, 1.0)]))
        group.addSublayer(badge.layer)
        Motion.reveal(badge.layer, timeline, at: rise.lowerBound + 0.25, from: 0.9, blur: 10)
        if context.event == .lowBattery {
            Motion.pulse(badge.battery.fill, timeline, from: rise.upperBound, count: 3, low: 0.3)
        }
    }

    private func loop(_ keyPath: String, from: Double, to: Double, duration: Double, offset: Double) -> CABasicAnimation {
        let animation = CABasicAnimation(keyPath: keyPath)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = duration
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timeOffset = offset
        animation.timingFunction = .smooth
        return animation
    }
}
