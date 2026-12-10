import AppKit

struct Sweep: OverlayStyle {
    static let id = "sweep"
    let name = "Sweep"
    let symbol = "minus"
    let positions: [Position] = [.bottom, .top]
    let defaults = StyleConfig(duration: 1.8, speed: 1, intensity: 0.6, opacity: 1, size: 1, position: .bottom)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let thickness = 3 * scale
        let atTop = context.settings.position == .top
        let y = atTop ? context.bounds.maxY - thickness / 2 : thickness / 2
        let width = context.bounds.width * CGFloat(max(context.level, 0.01))
        let travel = timeline.intro + 0.6

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.fade)

        let track = Layers.container(CGRect(x: 0, y: y - thickness / 2, width: context.bounds.width, height: thickness))
        track.backgroundColor = context.text.color.opacity(0.12).cgColor
        group.addSublayer(track)

        let glow = Layers.container(context.bounds).added(to: group)
        glow.glow(context.theme, intensity: context.intensity, boost: 0.8)
        let bar = Layers.gradient(context.theme, frame: CGRect(x: 0, y: y - thickness / 2, width: width, height: thickness))
        bar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bar.position = CGPoint(x: 0, y: y)
        bar.cornerRadius = thickness / 2
        glow.addSublayer(bar)
        bar.run(timeline.keyframes("bounds.size.width", [(0, 0.0), (travel, width), (timeline.total, width)], easing: .settle))

        let spark = Layers.dot(radius: thickness * (1.2 + CGFloat(context.intensity)), color: context.theme.color(at: 1))
        spark.position = CGPoint(x: width, y: y)
        glow.addSublayer(spark)
        spark.run(timeline.keyframes("position.x", [(0, 0.0), (travel, width), (timeline.total, width)], easing: .settle))
        spark.run(timeline.keyframes("transform.scale", [(0, 1.0), (travel, 1.6), (travel + 0.3, 1.0), (timeline.total, 1.0)]))

        guard context.text.showPercent || context.text.showLabel else { return }
        let parts = [context.text.showPercent ? context.percent : nil, context.text.showLabel ? context.label : nil]
        let label = Layers.text(parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "  ·  "), context.text, size: CGFloat(context.text.size) * scale * 0.62)
        let half = label.bounds.width / 2 + 12 * scale
        let offset = (atTop ? -1 : 1) * (label.bounds.height / 2 + 10 * scale + (atTop ? context.menuBarHeight : 0))
        label.position = CGPoint(x: min(max(width, half), context.bounds.width - half), y: y + offset)
        group.addSublayer(label)
        label.run(timeline.keyframes("opacity", [(0, 0.0), (travel - 0.2, 0.0), (travel + 0.1, 1.0), (timeline.total, 1.0)]))
    }
}
