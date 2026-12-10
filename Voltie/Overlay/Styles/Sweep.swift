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
        let thickness = 4 * scale
        let atTop = context.settings.position == .top
        let y = atTop ? context.bounds.maxY - thickness / 2 : thickness / 2
        let width = Double(context.bounds.width) * max(context.level, 0.01)
        let travel = (timeline.intro * 0.3)...(timeline.intro + 0.75)

        let group = Layers.container(context.bounds).added(to: root)
        group.run(timeline.fade)

        let track = Layers.container(CGRect(x: 0, y: y - thickness / 2, width: context.bounds.width, height: thickness))
        track.backgroundColor = context.text.color.opacity(0.1).cgColor
        group.addSublayer(track)

        let glow = Layers.container(context.bounds).added(to: group)
        glow.glow(context.theme, intensity: context.intensity, boost: 0.9)
        let bar = Layers.gradient(context.theme, frame: CGRect(x: 0, y: y - thickness / 2, width: width, height: thickness))
        bar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bar.position = CGPoint(x: 0, y: y)
        bar.cornerRadius = thickness / 2
        glow.addSublayer(bar)
        bar.run(timeline.keyframes("bounds.size.width", [(0, 0.0), (travel.lowerBound, 0.0), (travel.upperBound, width), (timeline.total, width)], easing: .settle))

        let shine = Layers.container(CGRect(x: 0, y: y - thickness / 2, width: width, height: thickness)).added(to: glow)
        shine.masksToBounds = true
        shine.cornerRadius = thickness / 2
        let band = CAGradientLayer()
        band.colors = [RGBA(0xFFFFFF, alpha: 0).cgColor, RGBA(0xFFFFFF, alpha: 0.75).cgColor, RGBA(0xFFFFFF, alpha: 0).cgColor]
        band.startPoint = CGPoint(x: 0, y: 0.5)
        band.endPoint = CGPoint(x: 1, y: 0.5)
        band.bounds = CGRect(x: 0, y: 0, width: 160 * scale, height: thickness)
        band.position = CGPoint(x: -80 * scale, y: thickness / 2)
        shine.addSublayer(band)
        band.run(timeline.keyframes("position.x", [(0, -80.0 * scale), (travel.upperBound, -80.0 * scale), (travel.upperBound + 0.9, width + 80 * scale), (timeline.total, width + 80 * scale)], easing: .smooth))

        let headFrames: [(Double, Any)] = [(0, 0.0), (travel.lowerBound, 0.0), (travel.upperBound, width), (timeline.total, width)]
        let bloom = Layers.radial(context.theme.glow, radius: 46 * scale, strength: 0.9)
        bloom.position = CGPoint(x: width, y: y)
        group.addSublayer(bloom)
        bloom.run(timeline.keyframes("position.x", headFrames, easing: .settle))
        bloom.run(timeline.keyframes("transform.scale", [(0, 0.6), (travel.upperBound, 1.2), (travel.upperBound + 0.5, 0.8), (timeline.total, 0.8)]))

        let head = Layers.dot(radius: thickness * 1.15, color: RGBA(0xFFFFFF).mix(context.theme.color(at: 1), 0.3))
        head.position = CGPoint(x: width, y: y)
        group.addSublayer(head)
        head.run(timeline.keyframes("position.x", headFrames, easing: .settle))

        var parts: [CALayer] = []
        if context.text.showPercent {
            parts.append(Layers.counter(context, size: context.textSize * 0.66, window: travel))
        }
        if context.showsLabel {
            parts.append(Layers.text(context.label, context.text, size: context.textSize * 0.5, weight: .medium, alpha: 0.7))
        }
        guard !parts.isEmpty else { return }
        let gap = 8 * scale
        let rowWidth = parts.map(\.bounds.width).reduce(0, +) + gap * CGFloat(parts.count - 1)
        let rowHeight = parts.map(\.bounds.height).max() ?? 0
        let caption = Layers.container(CGRect(x: 0, y: 0, width: rowWidth, height: rowHeight))
        var x: CGFloat = 0
        for part in parts {
            part.position = CGPoint(x: x + part.bounds.width / 2, y: rowHeight / 2)
            caption.addSublayer(part)
            x += part.bounds.width + gap
        }
        caption.shadowColor = RGBA(0x000000).cgColor
        caption.shadowOpacity = 0.6
        caption.shadowRadius = 6 * scale
        caption.shadowOffset = .zero
        let half = Double(rowWidth / 2 + 14 * scale)
        let clamp = { (value: Double) in min(max(value, half), Double(context.bounds.width) - half) }
        let offset = (atTop ? -1 : 1) * (rowHeight / 2 + 12 * scale + (atTop ? context.menuBarHeight : 0))
        caption.position = CGPoint(x: clamp(width), y: y + offset)
        group.addSublayer(caption)
        caption.run(timeline.keyframes("position.x", [(0, clamp(0)), (travel.lowerBound, clamp(0)), (travel.upperBound, clamp(width)), (timeline.total, clamp(width))], easing: .settle))
        Motion.reveal(caption, timeline, at: travel.lowerBound, blur: 5)
    }
}
