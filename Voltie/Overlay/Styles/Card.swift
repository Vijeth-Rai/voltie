import AppKit

struct Card: OverlayStyle {
    static let id = "card"
    let name = "Card"
    let symbol = "rectangle.stack"
    let positions: [Position] = [.topRight, .topLeft, .top, .bottomRight, .bottomLeft, .bottom]
    let defaults = StyleConfig(duration: 3, speed: 1, intensity: 0.6, opacity: 1, size: 1, position: .topRight)

    private func size(_ scale: CGFloat) -> CGSize {
        CGSize(width: 340 * scale, height: 84 * scale)
    }

    private func frame(_ settings: StyleConfig, bounds: CGRect, menuBarHeight: CGFloat) -> CGRect {
        let scale = CGFloat(settings.size)
        let card = size(scale)
        let margin = 14 * scale
        let unit = settings.position.unit
        let x: CGFloat = unit.x < 0 ? margin : unit.x > 0 ? bounds.maxX - margin - card.width : bounds.midX - card.width / 2
        let y: CGFloat = unit.y > 0 ? bounds.maxY - menuBarHeight - margin - card.height : margin + 70 * scale
        return CGRect(origin: CGPoint(x: x, y: y), size: card)
    }

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        frame(settings, bounds: CGRect(origin: .zero, size: geometry.size), menuBarHeight: geometry.menuBarHeight).insetBy(dx: -60, dy: -60)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let rect = frame(context.settings, bounds: context.bounds, menuBarHeight: context.menuBarHeight)
        let unit = context.settings.position.unit
        let fill = (timeline.intro * 0.5)...(timeline.intro + 0.7)

        let card = CALayer()
        card.frame = rect
        card.backgroundColor = context.theme.background.cgColor
        card.cornerRadius = 22 * scale
        card.borderWidth = max(1, scale * 0.75)
        card.borderColor = context.theme.color(at: 0.6).opacity(0.2).cgColor
        card.glow(context.theme, intensity: context.intensity, boost: 0.55)
        root.addSublayer(card)

        let travel: CGFloat = unit.x != 0 ? (rect.width + 40 * scale) * unit.x : (rect.height + 40 * scale) * (unit.y > 0 ? 1 : -1)
        let key = unit.x != 0 ? "position.x" : "position.y"
        let rest = unit.x != 0 ? Double(rect.midX) : Double(rect.midY)
        card.run(Motion.spring(key, from: rest + Double(travel), to: rest, timeline, damping: 22, stiffness: 260))
        card.run(timeline.keyframes("opacity", [(0, 0.0), (0.12, 1.0), (timeline.holdEnd + timeline.outro * 0.6, 1.0), (timeline.total, 0.0)]))

        let ringRadius = 24 * scale
        let ringWidth = 4.5 * scale
        let ringCenter = CGPoint(x: 18 * scale + ringRadius + ringWidth / 2, y: rect.height / 2)
        let track = Layers.shape(Shapes.ring(center: ringCenter, radius: ringRadius), stroke: context.text.color.opacity(0.1), lineWidth: ringWidth)
        card.addSublayer(track)
        let arc = Layers.shape(Shapes.arc(center: ringCenter, radius: ringRadius, from: .pi / 2, sweep: -2 * .pi * max(context.level, 0.01)), stroke: context.theme.color(at: 0.75), lineWidth: ringWidth)
        arc.glow(context.theme, intensity: context.intensity, boost: 0.35)
        card.addSublayer(arc)
        arc.run(timeline.keyframes("strokeEnd", [(0, 0.0), (fill.lowerBound, 0.0), (fill.upperBound, 1.0), (timeline.total, 1.0)], easing: .settle))

        let icon = glyph(for: context, in: CGRect(x: ringCenter.x - 9 * scale, y: ringCenter.y - 11 * scale, width: 18 * scale, height: 22 * scale), scale: scale)
        card.addSublayer(icon)
        Motion.reveal(icon, timeline, at: fill.lowerBound, from: 0.5, blur: 0)

        let title = Layers.text(context.label.isEmpty ? context.event.title : context.label, context.text, size: context.textSize * 0.7, weight: .semibold)
        let subtitle = Layers.text(context.event.detail, context.text, size: context.textSize * 0.56, weight: .regular, alpha: 0.6)
        let percent = context.text.showPercent ? Layers.counter(context, size: context.textSize * 0.95, window: fill) : nil
        let leading = ringCenter.x + ringRadius + ringWidth + 14 * scale
        let trailing = rect.width - 20 * scale - (percent.map { $0.bounds.width + 12 * scale } ?? 0)
        for layer in [title, subtitle] {
            layer.alignmentMode = .left
            layer.bounds.size.width = min(layer.bounds.width, max(trailing - leading, 0))
        }
        let lines: [CATextLayer] = context.text.showLabel ? [title, subtitle] : [subtitle]
        let block = lines.map(\.bounds.height).reduce(0, +) + CGFloat(lines.count - 1) * 2 * scale
        var y = rect.height / 2 + block / 2
        for (index, line) in lines.enumerated() {
            line.position = CGPoint(x: leading + line.bounds.width / 2, y: y - line.bounds.height / 2)
            y -= line.bounds.height + 2 * scale
            card.addSublayer(line)
            Motion.reveal(line, timeline, at: fill.lowerBound + 0.06 * Double(index + 1), from: 0.96, blur: 6)
        }
        if let percent {
            percent.position = CGPoint(x: rect.width - 20 * scale - percent.bounds.width / 2, y: rect.height / 2)
            card.addSublayer(percent)
            Motion.reveal(percent, timeline, at: fill.lowerBound + 0.18, from: 0.9, blur: 6)
        }
    }

    private func glyph(for context: StyleContext, in rect: CGRect, scale: CGFloat) -> CALayer {
        let color = context.text.color
        switch context.event {
        case .pluggedIn:
            return Layers.shape(Shapes.bolt(in: rect), fill: color)
        case .chargeLimit:
            return Layers.shape(Shapes.check(in: rect.insetBy(dx: 0, dy: 3 * scale)), stroke: color, lineWidth: 2.6 * scale)
        case .lowBattery:
            let path = CGMutablePath()
            let width = 3.4 * scale
            path.addRoundedRect(in: CGRect(x: rect.midX - width / 2, y: rect.minY + rect.height * 0.34, width: width, height: rect.height * 0.62), cornerWidth: width / 2, cornerHeight: width / 2)
            path.addEllipse(in: CGRect(x: rect.midX - width / 2, y: rect.minY + 1 * scale, width: width, height: width))
            return Layers.shape(path, fill: color)
        case .unplugged:
            let path = CGMutablePath()
            path.move(to: CGPoint(x: rect.minX + 2 * scale, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX - 2 * scale, y: rect.midY))
            return Layers.shape(path, stroke: color.opacity(0.75), lineWidth: 2.6 * scale)
        }
    }
}
