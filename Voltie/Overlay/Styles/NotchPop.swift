import AppKit

struct NotchPop: OverlayStyle {
    static let id = "notchPop"
    let name = "Notch Pop"
    let symbol = "rectangle.topthird.inset.filled"
    let positions: [Position] = [.top, .center, .bottom]
    let defaults = StyleConfig(duration: 2.4, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .top)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let scale = CGFloat(settings.size)
        let size = CGSize(width: 560 * scale, height: 210 * scale)
        let y: CGFloat
        switch settings.position {
        case .center: y = (geometry.size.height - size.height) / 2
        case .bottom: y = 0
        default: y = geometry.size.height - size.height
        }
        return CGRect(x: (geometry.size.width - size.width) / 2, y: y, width: size.width, height: size.height)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let attached = context.settings.position == .top
        let notch = attached ? context.notch : nil
        let lift = notch?.height ?? 0
        let rowHeight = 52 * scale
        let padding = 20 * scale
        let reveal = timeline.intro * 0.42
        let fill = (reveal + 0.05)...(timeline.intro + 0.65)

        let battery = Layers.battery(height: 16 * scale, context: context)
        battery.animateFill(timeline, window: fill)
        let percent = context.text.showPercent ? Layers.counter(context, size: context.textSize, window: fill) : nil
        let label = context.showsLabel ? Layers.text(context.label, context.text, size: context.textSize * 0.6, weight: .medium, alpha: 0.72) : nil

        let natural = padding * 2 + battery.layer.bounds.width
            + (label.map { $0.bounds.width + 12 * scale } ?? 0)
            + (percent.map { $0.bounds.width + 20 * scale } ?? 0)
        let width = min(max(natural, (notch?.width ?? 0) + 110 * scale, 250 * scale), 520 * scale)
        let expanded = CGSize(width: width, height: rowHeight + lift)
        let collapsed = CGSize(
            width: notch?.width ?? (attached ? 120 : 80) * scale,
            height: notch?.height ?? (attached ? 3 : 10) * scale
        )

        let anchor: CGPoint
        let origin: CGPoint
        switch context.settings.position {
        case .center:
            anchor = CGPoint(x: 0.5, y: 0.5)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.midY)
        case .bottom:
            anchor = CGPoint(x: 0.5, y: 0)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.minY + 90 * scale)
        default:
            anchor = CGPoint(x: 0.5, y: 1)
            origin = CGPoint(x: context.bounds.midX, y: context.bounds.maxY)
        }

        let radius = { (size: CGSize) -> CGFloat in attached ? min(size.height, 22 * scale) : size.height / 2 }
        let rect = { (size: CGSize) in NSValue(rect: CGRect(origin: .zero, size: size)) }

        let pill = CALayer()
        pill.anchorPoint = anchor
        pill.position = origin
        pill.bounds = CGRect(origin: .zero, size: collapsed)
        pill.cornerRadius = radius(collapsed)
        pill.backgroundColor = context.theme.background.cgColor
        pill.borderWidth = max(1, scale * 0.75)
        pill.borderColor = context.theme.color(at: 0.6).opacity(0.2).cgColor
        if attached {
            pill.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        }
        pill.glow(context.theme, intensity: context.intensity)
        pill.shadowOpacity = 0
        root.addSublayer(pill)

        pill.run(Motion.spring("bounds", from: rect(collapsed), to: rect(expanded), timeline))
        pill.run(Motion.spring("cornerRadius", from: radius(collapsed), to: radius(expanded), timeline))
        let glow = min(max(context.theme.glowStrength, 0), 1)
        pill.run(timeline.keyframes("shadowOpacity", [
            (0, 0.0), (timeline.intro, glow), (timeline.holdEnd, glow), (timeline.holdEnd + timeline.outro * 0.5, 0.0), (timeline.total, 0.0),
        ]))
        let visibleAtRest = notch != nil
        pill.run(timeline.keyframes("opacity", [
            (0, visibleAtRest ? 1.0 : 0.0), (0.12, 1.0), (timeline.holdEnd + timeline.outro * 0.8, 1.0), (timeline.total, visibleAtRest ? 1.0 : 0.0),
        ]))

        let row = Layers.container(CGRect(
            x: origin.x - expanded.width * anchor.x,
            y: origin.y - expanded.height * anchor.y,
            width: expanded.width,
            height: rowHeight
        )).added(to: root)
        let midY = row.bounds.midY

        battery.layer.position = CGPoint(x: padding + battery.layer.bounds.width / 2, y: midY)
        row.addSublayer(battery.layer)
        Motion.reveal(battery.layer, timeline, at: reveal)

        var trailing = row.bounds.maxX - padding
        if let percent {
            percent.position = CGPoint(x: trailing - percent.bounds.width / 2, y: midY)
            row.addSublayer(percent)
            Motion.reveal(percent, timeline, at: reveal + 0.1)
            trailing -= percent.bounds.width + 20 * scale
        }
        if let label {
            let leading = battery.layer.frame.maxX + 12 * scale
            label.bounds.size.width = min(label.bounds.width, max(trailing - leading, 0))
            label.position = CGPoint(x: leading + label.bounds.width / 2, y: midY)
            row.addSublayer(label)
            Motion.reveal(label, timeline, at: reveal + 0.05)
        }

        if context.event == .lowBattery {
            Motion.pulse(battery.fill, timeline, from: fill.upperBound, count: 3, low: 0.3)
        }
    }
}
