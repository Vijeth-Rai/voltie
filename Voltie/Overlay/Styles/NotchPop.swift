import AppKit

struct NotchPop: OverlayStyle {
    static let id = "notchPop"
    let name = "Notch Pop"
    let symbol = "rectangle.topthird.inset.filled"
    let positions: [Position] = [.top, .center, .bottom]
    let defaults = StyleConfig(duration: 2.2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .top)

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let position = context.settings.position
        let attached = position == .top
        let lift = attached ? (context.notch?.height ?? 0) : 0
        let contentHeight = 58 * scale
        let expanded = CGSize(width: 340 * scale, height: contentHeight + lift)
        let collapsed = CGSize(
            width: attached ? (context.notch?.width ?? 140 * scale) : 120 * scale,
            height: attached ? max(lift, 6 * scale) : 10 * scale
        )
        let overshoot = CGSize(width: expanded.width * 1.04, height: expanded.height * 1.06)

        let anchor: CGPoint
        let origin: CGPoint
        switch position {
        case .center:
            anchor = CGPoint(x: 0.5, y: 0.5)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.midY)
        case .bottom:
            anchor = CGPoint(x: 0.5, y: 0)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.minY + 28 * scale)
        default:
            anchor = CGPoint(x: 0.5, y: 1)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.maxY)
        }

        let pill = CALayer()
        pill.anchorPoint = anchor
        pill.position = origin
        pill.bounds = CGRect(origin: .zero, size: collapsed)
        pill.backgroundColor = context.theme.background.cgColor
        pill.borderColor = context.theme.color(at: 0.5).opacity(0.35).cgColor
        pill.borderWidth = attached ? 0 : max(1, scale)
        if attached {
            pill.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        }
        pill.glow(context.theme, intensity: context.intensity)
        root.addSublayer(pill)

        let radius = { (size: CGSize) in attached ? min(size.height, 24 * scale) : size.height / 2 }
        let rect = { (size: CGSize) in NSValue(rect: CGRect(origin: .zero, size: size)) }
        let intro = timeline.intro
        let holdEnd = timeline.holdEnd
        let total = timeline.total
        pill.run(timeline.keyframes("bounds", [
            (0, rect(collapsed)), (intro * 0.7, rect(overshoot)), (intro, rect(expanded)),
            (holdEnd, rect(expanded)), (total, rect(collapsed)),
        ]))
        pill.run(timeline.keyframes("cornerRadius", [
            (0, radius(collapsed)), (intro * 0.7, radius(overshoot)), (intro, radius(expanded)),
            (holdEnd, radius(expanded)), (total, radius(collapsed)),
        ]))
        pill.run(timeline.keyframes("opacity", [
            (0, attached && context.notch != nil ? 1.0 : 0.0), (intro * 0.3, 1.0),
            (holdEnd + timeline.outro * 0.7, 1.0), (total, 0.0),
        ]))

        let frame = CGRect(
            x: origin.x - expanded.width * anchor.x,
            y: origin.y - expanded.height * anchor.y,
            width: expanded.width,
            height: contentHeight
        )
        let content = Layers.container(frame).added(to: root)
        layoutContent(in: content, context: context)
        content.run(timeline.keyframes("opacity", [
            (0, 0.0), (intro * 0.55, 0.0), (intro, 1.0), (holdEnd, 1.0), (holdEnd + timeline.outro * 0.35, 0.0), (total, 0.0),
        ]))
        content.run(timeline.keyframes("transform.scale", [
            (0, 0.85), (intro * 0.55, 0.85), (intro, 1.0), (holdEnd, 1.0), (total, 0.9),
        ]))
    }

    private func layoutContent(in content: CALayer, context: StyleContext) {
        let scale = context.scale
        let padding = 22 * scale
        let midY = content.bounds.midY
        let textSize = CGFloat(context.text.size) * scale

        let battery = Layers.battery(height: 18 * scale, level: context.level, context: context)
        battery.layer.position = CGPoint(x: padding + battery.layer.bounds.width / 2, y: midY)
        content.addSublayer(battery.layer)
        battery.fill.run(context.timeline.keyframes("bounds.size.width", [
            (0, 0.0), (context.timeline.intro * 0.6, 0.0), (context.timeline.intro + 0.5, battery.fillWidth),
            (context.timeline.total, battery.fillWidth),
        ], easing: .settle))

        var trailing = content.bounds.maxX - padding
        if context.text.showPercent {
            let percent = Layers.text(context.percent, context.text, size: textSize)
            percent.position = CGPoint(x: trailing - percent.bounds.width / 2, y: midY)
            content.addSublayer(percent)
            trailing -= percent.bounds.width + 10 * scale
        }
        if context.text.showLabel, !context.label.isEmpty {
            let label = Layers.text(context.label, context.text, size: textSize * 0.62, weight: .medium, alpha: 0.75)
            let leading = battery.layer.frame.maxX + 12 * scale
            let available = max(trailing - leading, 0)
            label.bounds.size.width = min(label.bounds.width, available)
            label.truncationMode = .end
            label.position = CGPoint(x: leading + label.bounds.width / 2, y: midY)
            content.addSublayer(label)
        }
    }
}
