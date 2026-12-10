import AppKit

struct Halo: OverlayStyle {
    static let id = "halo"
    let name = "Halo"
    let symbol = "viewfinder"
    let positions: [Position] = [.bottom, .center, .top]
    let defaults = StyleConfig(duration: 2.2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .bottom)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let lineWidth = (3 + 5 * CGFloat(context.intensity)) * scale
        let frame = context.bounds.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        let draw = (timeline.intro * 0.25)...(timeline.intro + 0.8)

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.fade)

        let holder = Layers.container(context.bounds).added(to: group)
        holder.glow(context.theme, intensity: context.intensity, boost: 1.5)
        let fill = Layers.gradient(context.theme, frame: context.bounds, vertical: true)
        let mask = Layers.container(context.bounds)
        let strokeFrames: [(Double, Any)] = [(0, 0.0), (draw.lowerBound, 0.0), (draw.upperBound, context.level), (timeline.total, context.level)]
        for leftSide in [true, false] {
            let points = Shapes.halfFrame(in: frame, radius: 14 * scale, leftSide: leftSide)
            for (width, alpha) in [(lineWidth * 4, 0.28), (lineWidth, 1.0)] {
                let stroke = Layers.shape(Shapes.polyline(points), stroke: RGBA(0xFFFFFF, alpha: alpha), lineWidth: width)
                stroke.lineCap = .butt
                stroke.strokeEnd = CGFloat(context.level)
                stroke.run(timeline.keyframes("strokeEnd", strokeFrames, easing: .settle))
                mask.addSublayer(stroke)
            }

            let head = Layers.dot(radius: lineWidth * 0.9, color: RGBA(0xFFFFFF).mix(context.theme.color(at: 1), 0.3))
            head.glow(context.theme, intensity: 1, boost: 0.8)
            head.opacity = 0
            let trail = Shapes.truncated(points, fraction: context.level)
            head.position = trail.last ?? .zero
            group.addSublayer(head)
            head.run(Motion.follow(Shapes.polyline(trail), window: draw, timeline))
            head.run(timeline.keyframes("opacity", [(0, 0.0), (draw.lowerBound, 0.0), (draw.lowerBound + 0.1, 1.0), (draw.upperBound, 1.0), (draw.upperBound + 0.5, 0.0), (timeline.total, 0.0)]))
        }
        fill.mask = mask
        holder.addSublayer(fill)
        Motion.pulse(holder, timeline, from: draw.upperBound, count: 1 + Int((context.intensity * 2).rounded()), low: 0.55)

        let badge = Layers.badge(context, size: context.textSize, window: draw)
        let inset = badge.layer.bounds.height / 2 + lineWidth + 48 * scale + (context.settings.position == .top ? context.menuBarHeight : 0)
        badge.layer.position = context.settings.position.point(in: context.bounds, inset: inset)
        group.addSublayer(badge.layer)
        Motion.reveal(badge.layer, timeline, at: draw.lowerBound + 0.05)

        if context.event == .lowBattery {
            Motion.pulse(badge.battery.fill, timeline, from: draw.upperBound, count: 3, low: 0.3)
        }
    }
}
