import AppKit

extension CALayer {
    func applyContentsScale(_ scale: CGFloat) {
        contentsScale = scale
        mask?.applyContentsScale(scale)
        sublayers?.forEach { $0.applyContentsScale(scale) }
    }

    func glow(_ theme: Theme, intensity: Double, boost: Double = 1) {
        shadowColor = theme.glow.cgColor
        shadowOffset = .zero
        shadowRadius = CGFloat(theme.glowRadius * (0.4 + intensity * 0.6) * boost)
        shadowOpacity = Float(min(max(theme.glowStrength, 0), 1))
    }

    func run(_ animation: CAAnimation) {
        add(animation, forKey: nil)
    }

    func added(to parent: CALayer) -> Self {
        parent.addSublayer(self)
        return self
    }
}

struct BatteryGlyph {
    let layer: CALayer
    let fill: CALayer
    let fillWidth: CGFloat
}

enum Layers {
    static func container(_ frame: CGRect) -> CALayer {
        let layer = CALayer()
        layer.frame = frame
        return layer
    }

    static func gradient(_ theme: Theme, frame: CGRect, type: CAGradientLayerType = .axial, vertical: Bool = false) -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.type = type
        layer.frame = frame
        let colors = theme.gradient.isEmpty ? [theme.glow] : theme.gradient
        layer.colors = (colors.count == 1 ? colors + colors : colors).map(\.cgColor)
        layer.startPoint = vertical ? CGPoint(x: 0.5, y: 0) : CGPoint(x: 0, y: 0.5)
        layer.endPoint = vertical ? CGPoint(x: 0.5, y: 1) : CGPoint(x: 1, y: 0.5)
        return layer
    }

    static func shape(_ path: CGPath, fill: RGBA? = nil, stroke: RGBA? = nil, lineWidth: CGFloat = 1) -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.path = path
        layer.fillColor = fill?.cgColor
        layer.strokeColor = stroke?.cgColor
        layer.lineWidth = lineWidth
        layer.lineCap = .round
        layer.lineJoin = .round
        return layer
    }

    static func dot(radius: CGFloat, color: RGBA) -> CALayer {
        let layer = CALayer()
        layer.bounds = CGRect(x: 0, y: 0, width: radius * 2, height: radius * 2)
        layer.cornerRadius = radius
        layer.backgroundColor = color.cgColor
        return layer
    }

    static func text(_ string: String, _ config: TextConfig, size: CGFloat, weight: FontWeight? = nil, alpha: Double = 1) -> CATextLayer {
        let attributed = NSAttributedString(string: string, attributes: [
            .font: config.font(size: size, weight: weight),
            .foregroundColor: config.color.opacity(alpha).nsColor,
        ])
        let measured = attributed.size()
        let layer = CATextLayer()
        layer.string = attributed
        layer.alignmentMode = .center
        layer.isWrapped = false
        layer.truncationMode = .none
        layer.bounds = CGRect(x: 0, y: 0, width: ceil(measured.width) + 2, height: ceil(measured.height))
        return layer
    }

    static func battery(height: CGFloat, level: Double, context: StyleContext) -> BatteryGlyph {
        let width = height * 2
        let line = max(1, height * 0.09)
        let tint = context.text.color.opacity(0.55)
        let root = CALayer()
        root.bounds = CGRect(x: 0, y: 0, width: width + height * 0.2, height: height)

        let body = CGRect(x: 0, y: 0, width: width, height: height).insetBy(dx: line / 2, dy: line / 2)
        root.addSublayer(shape(CGPath(roundedRect: body, cornerWidth: height * 0.28, cornerHeight: height * 0.28, transform: nil), stroke: tint, lineWidth: line))
        let nub = CGRect(x: width + height * 0.06, y: height * 0.32, width: height * 0.12, height: height * 0.36)
        root.addSublayer(shape(CGPath(roundedRect: nub, cornerWidth: height * 0.05, cornerHeight: height * 0.05, transform: nil), fill: tint))

        let inset = height * 0.17
        let fillWidth = (width - inset * 2) * CGFloat(max(level, 0.05))
        let fill = gradient(context.theme, frame: CGRect(x: inset, y: inset, width: fillWidth, height: height - inset * 2))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: inset, y: height / 2)
        fill.cornerRadius = height * 0.14
        root.addSublayer(fill)

        if context.event.isCharging {
            let size = height * 0.78
            let frame = CGRect(x: (width - size) / 2, y: (height - size) / 2, width: size, height: size)
            root.addSublayer(shape(Shapes.bolt(in: frame), fill: context.text.color, stroke: context.theme.background, lineWidth: max(1, height * 0.07)))
        }
        return BatteryGlyph(layer: root, fill: fill, fillWidth: fillWidth)
    }

    static func badge(_ context: StyleContext, size: CGFloat, background: Bool) -> CALayer {
        let scale = context.scale
        let gap = 8 * scale
        let battery = Layers.battery(height: size * 0.62, level: context.level, context: context)
        var row: [CALayer] = [battery.layer]
        if context.text.showPercent {
            row.append(text(context.percent, context.text, size: size))
        }
        let rowWidth = row.map(\.bounds.width).reduce(0, +) + gap * CGFloat(row.count - 1)
        let rowHeight = row.map(\.bounds.height).max() ?? 0
        let caption = context.text.showLabel && !context.label.isEmpty
            ? text(context.label, context.text, size: size * 0.5, weight: .medium, alpha: 0.75)
            : nil

        let padding = background ? 16 * scale : 0
        let contentWidth = max(rowWidth, caption?.bounds.width ?? 0)
        let contentHeight = rowHeight + (caption.map { $0.bounds.height + 2 * scale } ?? 0)
        let badge = CALayer()
        badge.bounds = CGRect(x: 0, y: 0, width: contentWidth + padding * 2, height: contentHeight + padding * 1.4)
        if background {
            badge.backgroundColor = context.theme.background.cgColor
            badge.cornerRadius = min(badge.bounds.height / 2, 22 * scale)
            badge.glow(context.theme, intensity: context.intensity, boost: 0.6)
        }

        var x = badge.bounds.midX - rowWidth / 2
        let rowY = badge.bounds.maxY - padding * 0.7 - rowHeight / 2
        for layer in row {
            layer.position = CGPoint(x: x + layer.bounds.width / 2, y: rowY)
            badge.addSublayer(layer)
            x += layer.bounds.width + gap
        }
        if let caption {
            caption.position = CGPoint(x: badge.bounds.midX, y: padding * 0.7 + caption.bounds.height / 2)
            badge.addSublayer(caption)
        }
        return badge
    }
}

enum Shapes {
    static func point(_ center: CGPoint, _ radius: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
    }

    static func arc(center: CGPoint, radius: CGFloat, from start: Double, sweep: Double) -> CGPath {
        let path = CGMutablePath()
        let steps = max(1, Int((abs(sweep) / (.pi / 2)).rounded(.up)))
        let step = sweep / Double(steps)
        path.move(to: point(center, radius, start))
        for index in 0..<steps {
            let from = start + step * Double(index)
            path.addArc(center: center, radius: radius, startAngle: from, endAngle: from + step, clockwise: step < 0)
        }
        return path
    }

    static func bolt(in rect: CGRect) -> CGPath {
        let points: [(CGFloat, CGFloat)] = [(0.62, 1.0), (0.16, 0.44), (0.46, 0.44), (0.36, 0.0), (0.84, 0.58), (0.54, 0.58)]
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: rect.minX + $0.0 * rect.width, y: rect.minY + $0.1 * rect.height) })
        path.closeSubpath()
        return path
    }

    static func ring(center: CGPoint, radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil)
    }

    static func halfFrame(in rect: CGRect, radius: CGFloat, leftSide: Bool) -> CGPath {
        let path = CGMutablePath()
        let edge = leftSide ? rect.minX : rect.maxX
        let inward: CGFloat = leftSide ? radius : -radius
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: edge + inward, y: rect.minY))
        path.addArc(tangent1End: CGPoint(x: edge, y: rect.minY), tangent2End: CGPoint(x: edge, y: rect.minY + radius), radius: radius)
        path.addLine(to: CGPoint(x: edge, y: rect.maxY - radius))
        path.addArc(tangent1End: CGPoint(x: edge, y: rect.maxY), tangent2End: CGPoint(x: edge + inward, y: rect.maxY), radius: radius)
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return path
    }
}
