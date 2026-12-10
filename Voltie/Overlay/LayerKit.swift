import AppKit
import CoreImage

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
        add(animation, forKey: "voltie.\(animationKeys()?.count ?? 0)")
    }

    func added(to parent: CALayer) -> Self {
        parent.addSublayer(self)
        return self
    }

    func advance(by offset: CFTimeInterval) {
        let start = convertTime(CACurrentMediaTime(), from: nil) - offset
        for key in animationKeys() ?? [] {
            guard let animation = animation(forKey: key)?.copy() as? CAAnimation else { continue }
            animation.beginTime = start
            add(animation, forKey: key)
        }
        mask?.advance(by: offset)
        sublayers?.forEach { $0.advance(by: offset) }
    }
}

enum Motion {
    static func reveal(_ layer: CALayer, _ timeline: Timeline, at start: Double, leave: Double? = nil, from scale: Double = 0.88, blur: Double = 7) {
        let shown = start + 0.36
        let exit = leave ?? timeline.holdEnd
        let gone = exit + 0.24
        layer.run(timeline.keyframes("opacity", [(0, 0.0), (start, 0.0), (shown, 1.0), (exit, 1.0), (gone, 0.0), (timeline.total, 0.0)]))
        layer.run(timeline.keyframes("transform.scale", [(0, scale), (start, scale), (shown, 1.0), (exit, 1.0), (gone, 0.95), (timeline.total, 0.95)], easing: .snappy))
        guard blur > 0, let filter = CIFilter(name: "CIGaussianBlur") else { return }
        filter.name = "blur"
        filter.setDefaults()
        filter.setValue(0, forKey: kCIInputRadiusKey)
        layer.filters = [filter]
        layer.run(timeline.keyframes("filters.blur.inputRadius", [(0, blur), (start, blur), (shown, 0.0), (exit, 0.0), (gone, blur * 0.7), (timeline.total, blur * 0.7)]))
    }

    static func spring(_ keyPath: String, from: Any, to: Any, _ timeline: Timeline, delay: Double = 0, damping: CGFloat = 19, stiffness: CGFloat = 240) -> CAAnimationGroup {
        let open = CASpringAnimation(keyPath: keyPath)
        open.fromValue = from
        open.toValue = to
        open.mass = 1
        open.stiffness = stiffness
        open.damping = damping
        open.beginTime = delay
        open.duration = open.settlingDuration
        open.fillMode = .both
        let close = CABasicAnimation(keyPath: keyPath)
        close.fromValue = to
        close.toValue = from
        close.beginTime = timeline.holdEnd
        close.duration = timeline.outro
        close.timingFunction = .smooth
        close.fillMode = .forwards
        return timeline.group([open, close])
    }

    static func follow(_ path: CGPath, window: ClosedRange<Double>, _ timeline: Timeline) -> CAAnimationGroup {
        let move = CAKeyframeAnimation(keyPath: "position")
        move.path = path
        move.calculationMode = .paced
        move.beginTime = window.lowerBound
        move.duration = max(window.upperBound - window.lowerBound, 0.01)
        move.timingFunction = .settle
        move.fillMode = .both
        return timeline.group([move])
    }

    static func pulse(_ layer: CALayer, _ timeline: Timeline, from start: Double, count: Int, low: Double = 0.45) {
        let span = max(timeline.holdEnd - start, 0.01)
        var frames: [(Double, Any)] = [(0, 1.0), (start, 1.0)]
        for index in 0..<max(count, 1) {
            let begin = start + span * Double(index) / Double(max(count, 1))
            let step = span / Double(max(count, 1))
            frames.append((begin + step / 2, low))
            frames.append((begin + step, 1.0))
        }
        frames.append((timeline.total, 1.0))
        layer.run(timeline.keyframes("opacity", frames))
    }
}

struct BatteryGlyph {
    let layer: CALayer
    let fill: CALayer
    let fillWidth: CGFloat

    func animateFill(_ timeline: Timeline, window: ClosedRange<Double>) {
        fill.run(timeline.keyframes("bounds.size.width", [
            (0, 0.0), (window.lowerBound, 0.0), (window.upperBound, Double(fillWidth)), (timeline.total, Double(fillWidth)),
        ], easing: .settle))
    }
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

    static func radial(_ color: RGBA, radius: CGFloat, strength: Double = 1) -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.colors = [color.opacity(strength).cgColor, color.opacity(strength * 0.35).cgColor, color.opacity(0).cgColor]
        layer.locations = [0, 0.45, 1]
        layer.startPoint = CGPoint(x: 0.5, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 1)
        layer.bounds = CGRect(x: 0, y: 0, width: radius * 2, height: radius * 2)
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

    static func attributed(_ string: String, _ config: TextConfig, size: CGFloat, weight: FontWeight? = nil, alpha: Double = 1, kern: CGFloat = 0) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [
            .font: config.font(size: size, weight: weight),
            .foregroundColor: config.color.opacity(alpha).nsColor,
            .kern: kern,
        ])
    }

    static func text(_ string: String, _ config: TextConfig, size: CGFloat, weight: FontWeight? = nil, alpha: Double = 1, kern: CGFloat = 0) -> CATextLayer {
        let attributed = attributed(string, config, size: size, weight: weight, alpha: alpha, kern: kern)
        let measured = attributed.size()
        let layer = CATextLayer()
        layer.string = attributed
        layer.alignmentMode = .center
        layer.isWrapped = false
        layer.truncationMode = .end
        layer.bounds = CGRect(x: 0, y: 0, width: ceil(measured.width) + 2, height: ceil(measured.height))
        return layer
    }

    static func counter(_ context: StyleContext, size: CGFloat, weight: FontWeight? = nil, window: ClosedRange<Double>) -> CALayer {
        let target = context.percentValue
        let final = attributed("\(target)%", context.text, size: size, weight: weight)
        let measured = final.size()
        let bounds = CGRect(x: 0, y: 0, width: ceil(measured.width) + 2, height: ceil(measured.height))
        let layer = CALayer()
        layer.bounds = bounds
        var cache: [Int: CGImage] = [:]
        let image = { (value: Int) -> CGImage? in
            if let cached = cache[value] { return cached }
            let rendered = render(attributed("\(value)%", context.text, size: size, weight: weight), size: bounds.size, scale: context.rasterScale)
            cache[value] = rendered
            return rendered
        }
        layer.contents = image(target)

        let steps = min(max(target, 1), 32)
        let values = (0...steps).map { step -> Int in
            let progress = Double(step) / Double(steps)
            return Int((Double(target) * (1 - pow(1 - progress, 3))).rounded())
        }
        let images = values.compactMap(image)
        guard images.count == values.count, images.count > 1 else { return layer }
        let total = context.timeline.total
        let span = window.upperBound - window.lowerBound
        var keyTimes: [NSNumber] = [0]
        for index in 1..<images.count {
            keyTimes.append(NSNumber(value: min((window.lowerBound + span * Double(index) / Double(images.count - 1)) / total, 1)))
        }
        keyTimes.append(1)
        let animation = CAKeyframeAnimation(keyPath: "contents")
        animation.values = images
        animation.keyTimes = keyTimes
        animation.calculationMode = .discrete
        animation.duration = total
        animation.fillMode = .both
        animation.isRemovedOnCompletion = false
        layer.run(animation)
        return layer
    }

    static func render(_ text: NSAttributedString, size: CGSize, scale: CGFloat) -> CGImage? {
        let width = max(Int((size.width * scale).rounded(.up)), 1)
        let height = max(Int((size.height * scale).rounded(.up)), 1)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.scaleBy(x: scale, y: scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let measured = text.size()
        text.draw(at: CGPoint(x: (size.width - measured.width) / 2, y: (size.height - measured.height) / 2))
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()
    }

    static func battery(height: CGFloat, context: StyleContext) -> BatteryGlyph {
        let width = height * 2
        let line = max(1, height * 0.085)
        let tint = context.text.color.opacity(0.5)
        let root = CALayer()
        root.bounds = CGRect(x: 0, y: 0, width: width + height * 0.2, height: height)

        let body = CGRect(x: 0, y: 0, width: width, height: height).insetBy(dx: line / 2, dy: line / 2)
        root.addSublayer(shape(CGPath(roundedRect: body, cornerWidth: height * 0.3, cornerHeight: height * 0.3, transform: nil), stroke: tint, lineWidth: line))
        let nub = CGRect(x: width + height * 0.06, y: height * 0.33, width: height * 0.11, height: height * 0.34)
        root.addSublayer(shape(CGPath(roundedRect: nub, cornerWidth: height * 0.05, cornerHeight: height * 0.05, transform: nil), fill: tint))

        let inset = height * 0.18
        let fillWidth = (width - inset * 2) * CGFloat(max(context.level, 0.06))
        let fill = gradient(context.theme, frame: CGRect(x: inset, y: inset, width: fillWidth, height: height - inset * 2))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: inset, y: height / 2)
        fill.cornerRadius = height * 0.15
        fill.shadowColor = context.theme.glow.cgColor
        fill.shadowRadius = height * 0.3
        fill.shadowOpacity = Float(context.theme.glowStrength * 0.8)
        fill.shadowOffset = .zero
        root.addSublayer(fill)

        if context.event.isCharging {
            let size = height * 0.74
            let frame = CGRect(x: (width - size) / 2, y: (height - size) / 2, width: size, height: size)
            root.addSublayer(shape(Shapes.bolt(in: frame), fill: context.text.color, stroke: context.theme.background, lineWidth: max(1, height * 0.08)))
        }
        return BatteryGlyph(layer: root, fill: fill, fillWidth: fillWidth)
    }

    static func badge(_ context: StyleContext, size: CGFloat, window: ClosedRange<Double>, glass: Bool = false) -> (layer: CALayer, battery: BatteryGlyph) {
        let scale = context.scale
        let gap = 9 * scale
        let battery = Layers.battery(height: size * 0.6, context: context)
        battery.animateFill(context.timeline, window: window)
        var row: [CALayer] = [battery.layer]
        if context.text.showPercent {
            row.append(counter(context, size: size, window: window))
        }
        let rowWidth = row.map(\.bounds.width).reduce(0, +) + gap * CGFloat(row.count - 1)
        let rowHeight = row.map(\.bounds.height).max() ?? 0
        let caption = context.showsLabel ? text(context.label, context.text, size: size * 0.52, weight: .medium, alpha: 0.7) : nil

        let horizontal = 20 * scale
        let vertical = 12 * scale
        let spacing = caption == nil ? 0 : 1 * scale
        let contentWidth = max(rowWidth, caption?.bounds.width ?? 0)
        let contentHeight = rowHeight + (caption.map { $0.bounds.height + spacing } ?? 0)
        let badge = CALayer()
        badge.bounds = CGRect(x: 0, y: 0, width: contentWidth + horizontal * 2, height: contentHeight + vertical * 2)
        badge.cornerRadius = min(badge.bounds.height / 2, 24 * scale)
        badge.borderWidth = max(1, scale * 0.75)
        if glass {
            badge.backgroundColor = context.theme.color(at: 0.5).mix(RGBA(0xFFFFFF), 0.35).opacity(0.12).cgColor
            badge.borderColor = RGBA(0xFFFFFF, alpha: 0.2).cgColor
            let sheen = CAGradientLayer()
            sheen.frame = badge.bounds
            sheen.cornerRadius = badge.cornerRadius
            sheen.colors = [RGBA(0xFFFFFF, alpha: 0).cgColor, RGBA(0xFFFFFF, alpha: 0.12).cgColor]
            sheen.startPoint = CGPoint(x: 0.5, y: 0)
            sheen.endPoint = CGPoint(x: 0.5, y: 1)
            badge.addSublayer(sheen)
            ([battery.layer] + row.dropFirst() + [caption].compactMap { $0 }).forEach { softShadow($0, radius: 8 * scale, opacity: 0.35) }
        } else {
            badge.backgroundColor = context.theme.background.cgColor
            badge.borderColor = context.theme.color(at: 0.6).opacity(0.22).cgColor
            badge.glow(context.theme, intensity: context.intensity, boost: 0.7)
        }

        var x = badge.bounds.midX - rowWidth / 2
        let rowY = badge.bounds.maxY - vertical - rowHeight / 2
        for layer in row {
            layer.position = CGPoint(x: x + layer.bounds.width / 2, y: rowY)
            badge.addSublayer(layer)
            x += layer.bounds.width + gap
        }
        if let caption {
            caption.position = CGPoint(x: badge.bounds.midX, y: vertical + caption.bounds.height / 2)
            badge.addSublayer(caption)
        }
        return (badge, battery)
    }
}

struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E3779B97F4A7C15 | 1
    }

    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 11) / Double(UInt64(1) << 53)
    }

    mutating func next(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + (range.upperBound - range.lowerBound) * next()
    }
}

extension Layers {
    static func stack(_ context: StyleContext, size: CGFloat, weight: FontWeight? = nil, labelScale: CGFloat = 0.46, window: ClosedRange<Double>) -> CALayer {
        var items: [CALayer] = []
        if context.text.showPercent {
            items.append(counter(context, size: size, weight: weight, window: window))
        }
        if context.showsLabel {
            items.append(text(context.label, context.text, size: size * labelScale, weight: .medium, alpha: 0.7))
        }
        let width = items.map(\.bounds.width).max() ?? 0
        let height = items.map(\.bounds.height).reduce(0, +)
        let stack = CALayer()
        stack.bounds = CGRect(x: 0, y: 0, width: width, height: height)
        var y = height
        for item in items {
            item.position = CGPoint(x: width / 2, y: y - item.bounds.height / 2)
            y -= item.bounds.height
            stack.addSublayer(item)
        }
        return stack
    }

    static func veil(at point: CGPoint, size: CGSize, strength: Double) -> CAGradientLayer {
        let veil = CAGradientLayer()
        veil.type = .radial
        veil.colors = [RGBA(0x000000, alpha: strength).cgColor, RGBA(0x000000, alpha: strength * 0.55).cgColor, RGBA(0x000000, alpha: 0).cgColor]
        veil.locations = [0, 0.45, 1]
        veil.startPoint = CGPoint(x: 0.5, y: 0.5)
        veil.endPoint = CGPoint(x: 1, y: 1)
        veil.bounds = CGRect(origin: .zero, size: size)
        veil.position = point
        return veil
    }

    static func softShadow(_ layer: CALayer, radius: CGFloat, opacity: Float = 0.45) {
        layer.shadowColor = RGBA(0x000000).cgColor
        layer.shadowOpacity = opacity
        layer.shadowRadius = radius
        layer.shadowOffset = .zero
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

    static func check(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.52))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.4, y: rect.minY + rect.height * 0.24))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.88, y: rect.minY + rect.height * 0.78))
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

    static func polyline(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        return path
    }

    static func halfFrame(in rect: CGRect, radius: CGFloat, leftSide: Bool) -> [CGPoint] {
        let edge = leftSide ? rect.minX : rect.maxX
        let inward: CGFloat = leftSide ? 1 : -1
        let bottomCorner = CGPoint(x: edge + inward * radius, y: rect.minY + radius)
        let topCorner = CGPoint(x: edge + inward * radius, y: rect.maxY - radius)
        let side = leftSide ? Double.pi : 0
        var points = [CGPoint(x: rect.midX, y: rect.minY)]
        points += corner(bottomCorner, radius, from: -Double.pi / 2, to: leftSide ? -Double.pi : 0)
        points += corner(topCorner, radius, from: side, to: Double.pi / 2)
        points.append(CGPoint(x: rect.midX, y: rect.maxY))
        return points
    }

    static func truncated(_ points: [CGPoint], fraction: Double) -> [CGPoint] {
        let lengths = zip(points, points.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var remaining = lengths.reduce(0, +) * CGFloat(min(max(fraction, 0), 1))
        var result = [points[0]]
        for (index, length) in lengths.enumerated() {
            if remaining >= length {
                result.append(points[index + 1])
                remaining -= length
            } else {
                let t = length > 0 ? remaining / length : 0
                let a = points[index], b = points[index + 1]
                result.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                break
            }
        }
        return result
    }

    private static func corner(_ center: CGPoint, _ radius: CGFloat, from start: Double, to end: Double) -> [CGPoint] {
        (0...10).map { point(center, radius, start + (end - start) * Double($0) / 10) }
    }
}
