import AppKit

struct Halo: OverlayStyle {
    static let id = "halo"
    let name = "Halo"
    let symbol = "viewfinder"
    let positions: [Position] = [.bottom, .center, .top]
    let defaults = StyleConfig(duration: 2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .bottom)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let lineWidth = (4 + 6 * CGFloat(context.intensity)) * scale
        let frame = context.bounds.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        let cornerRadius = 12 * scale
        let draw = timeline.intro + 0.7

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.fade)

        let holder = Layers.container(context.bounds).added(to: group)
        holder.glow(context.theme, intensity: context.intensity, boost: 1.6)
        let fill = Layers.gradient(context.theme, frame: context.bounds, vertical: true)
        let mask = Layers.container(context.bounds)
        for leftSide in [true, false] {
            let half = Layers.shape(Shapes.halfFrame(in: frame, radius: cornerRadius, leftSide: leftSide), stroke: RGBA(0xFFFFFF), lineWidth: lineWidth)
            half.lineCap = .butt
            half.strokeEnd = CGFloat(context.level)
            half.run(timeline.keyframes("strokeEnd", [(0, 0.0), (draw, context.level), (timeline.total, context.level)], easing: .settle))
            mask.addSublayer(half)
        }
        fill.mask = mask
        holder.addSublayer(fill)

        let pulses = 1 + Int((context.intensity * 3).rounded())
        let span = max(timeline.holdEnd - draw, 0.01)
        var frames: [(Double, Any)] = [(0, 1.0), (draw, 1.0)]
        for pulse in 0..<pulses {
            let start = draw + span * Double(pulse) / Double(pulses)
            frames.append((start + span / Double(pulses) / 2, 0.55))
            frames.append((start + span / Double(pulses), 1.0))
        }
        frames.append((timeline.total, 1.0))
        holder.run(timeline.keyframes("opacity", frames))

        let badge = Layers.badge(context, size: CGFloat(context.text.size) * scale, background: true)
        let inset = badge.bounds.height / 2 + lineWidth + 40 * scale + (context.settings.position == .top ? context.menuBarHeight : 0)
        badge.position = context.settings.position.point(in: context.bounds, inset: inset)
        group.addSublayer(badge)
        badge.run(timeline.keyframes("transform.scale", [(0, 0.7), (timeline.intro, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.94)], easing: .snappy))
    }
}
