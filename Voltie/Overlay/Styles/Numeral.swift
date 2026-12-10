import AppKit

struct Numeral: OverlayStyle {
    static let id = "numeral"
    let name = "Numeral"
    let symbol = "textformat.123"
    let positions: [Position] = Position.allCases
    let defaults = StyleConfig(duration: 2.4, speed: 1, intensity: 0.6, opacity: 1, size: 1, position: .center)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let point = center(settings, bounds: CGRect(origin: .zero, size: geometry.size), menuBarHeight: geometry.menuBarHeight)
        let scale = CGFloat(settings.size)
        return CGRect(x: point.x - 300 * scale, y: point.y - 190 * scale, width: 600 * scale, height: 380 * scale)
    }

    private func center(_ settings: StyleConfig, bounds: CGRect, menuBarHeight: CGFloat) -> CGPoint {
        settings.position.point(in: bounds, inset: 150 * CGFloat(settings.size) + menuBarHeight)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let point = center(context.settings, bounds: context.bounds, menuBarHeight: context.menuBarHeight)
        let count = (timeline.intro * 0.35)...(timeline.intro + 0.8)

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.keyframes("opacity", [(0, 0.0), (0.2, 1.0), (timeline.holdEnd, 1.0), (timeline.total, 0.0)]))

        group.addSublayer(Layers.veil(at: point, size: CGSize(width: 660 * scale, height: 440 * scale), strength: 0.55 + 0.2 * context.intensity))

        let tint = Layers.radial(context.theme.glow, radius: 180 * scale, strength: 0.18 + 0.2 * context.intensity)
        tint.position = point
        group.addSublayer(tint)

        var blocks: [CALayer] = []
        if context.event.isCharging || context.event == .lowBattery {
            let glyphSize = CGSize(width: 20 * scale, height: 30 * scale)
            let glyph = Layers.gradient(context.theme, frame: CGRect(origin: .zero, size: glyphSize), vertical: true)
            let shape = Layers.shape(context.event == .lowBattery ? warning(in: CGRect(origin: .zero, size: glyphSize)) : Shapes.bolt(in: CGRect(origin: .zero, size: glyphSize)), fill: RGBA(0xFFFFFF))
            shape.frame = glyph.bounds
            glyph.mask = shape
            let holder = Layers.container(glyph.bounds)
            holder.glow(context.theme, intensity: context.intensity, boost: 0.6)
            holder.addSublayer(glyph)
            blocks.append(holder)
        }

        let figure = context.text.showPercent ? Layers.counter(context, size: context.textSize * 4.2, weight: .light, window: count) : nil
        if let figure { blocks.append(figure) }

        let meterWidth = 200 * scale
        let meter = Layers.container(CGRect(x: 0, y: 0, width: meterWidth, height: 3 * scale))
        meter.backgroundColor = context.text.color.opacity(0.14).cgColor
        meter.cornerRadius = 1.5 * scale
        let fillWidth = Double(meterWidth) * max(context.level, 0.02)
        let fill = Layers.gradient(context.theme, frame: meter.bounds)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: 0, y: meter.bounds.midY)
        fill.bounds.size.width = CGFloat(fillWidth)
        fill.cornerRadius = 1.5 * scale
        fill.glow(context.theme, intensity: context.intensity, boost: 0.4)
        meter.addSublayer(fill)
        fill.run(timeline.keyframes("bounds.size.width", [(0, 0.0), (count.lowerBound, 0.0), (count.upperBound, fillWidth), (timeline.total, fillWidth)], easing: .settle))
        blocks.append(meter)

        if context.showsLabel {
            blocks.append(Layers.text(context.label.uppercased(), context.text, size: context.textSize * 0.5, weight: .semibold, alpha: 0.72, kern: 2.4 * scale))
        }

        let gaps: [CGFloat] = blocks.indices.map { index in
            guard index > 0 else { return 0 }
            return blocks[index] === meter || blocks[index - 1] === meter ? 18 * scale : 4 * scale
        }
        let total = blocks.map(\.bounds.height).reduce(0, +) + gaps.reduce(0, +)
        var y = point.y + total / 2
        for (index, block) in blocks.enumerated() {
            y -= gaps[index]
            block.position = CGPoint(x: point.x, y: y - block.bounds.height / 2)
            y -= block.bounds.height
            group.addSublayer(block)
            Motion.reveal(block, timeline, at: count.lowerBound + Double(index) * 0.07, from: 0.94, blur: 10)
        }

        if context.event == .lowBattery {
            Motion.pulse(fill, timeline, from: count.upperBound, count: 3, low: 0.3)
        }
    }

    private func warning(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        let width = rect.width * 0.28
        path.addRoundedRect(in: CGRect(x: rect.midX - width / 2, y: rect.minY + rect.height * 0.32, width: width, height: rect.height * 0.68), cornerWidth: width / 2, cornerHeight: width / 2)
        path.addEllipse(in: CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: width))
        return path
    }
}
