import AppKit

struct Cells: OverlayStyle {
    static let id = "cells"
    let name = "Cells"
    let symbol = "battery.100"
    let positions: [Position] = Position.allCases
    let defaults = StyleConfig(duration: 2.4, speed: 1, intensity: 0.65, opacity: 1, size: 1, position: .center)

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        let point = center(settings, bounds: CGRect(origin: .zero, size: geometry.size), menuBarHeight: geometry.menuBarHeight)
        let scale = CGFloat(settings.size)
        return CGRect(x: point.x - 280 * scale, y: point.y - 190 * scale, width: 560 * scale, height: 380 * scale)
    }

    private func center(_ settings: StyleConfig, bounds: CGRect, menuBarHeight: CGFloat) -> CGPoint {
        settings.position.point(in: bounds, inset: 140 * CGFloat(settings.size) + menuBarHeight)
    }

    func render(in root: CALayer, context: StyleContext) {
        let scale = context.scale
        let timeline = context.timeline
        let point = center(context.settings, bounds: context.bounds, menuBarHeight: context.menuBarHeight)
        let segments = 10
        let stagger = 0.075
        let start = timeline.intro * 0.5
        let lit = context.level * Double(segments)
        let litCount = max(Int(lit.rounded(.up)), 1)
        let finish = start + stagger * Double(litCount) + 0.25

        let body = CGSize(width: 224 * scale, height: 96 * scale)
        let stack = Layers.stack(context, size: context.textSize * 1.05, window: start...finish)
        let panelSize = CGSize(width: body.width + 76 * scale, height: body.height + stack.bounds.height + 78 * scale)
        let panel = CALayer()
        panel.bounds = CGRect(origin: .zero, size: panelSize)
        panel.position = point
        panel.backgroundColor = context.theme.background.cgColor
        panel.cornerRadius = 34 * scale
        panel.borderWidth = max(1, scale * 0.75)
        panel.borderColor = context.theme.color(at: 0.6).opacity(0.2).cgColor
        panel.glow(context.theme, intensity: context.intensity, boost: 0.6)
        root.addSublayer(panel)
        panel.run(Motion.spring("transform.scale", from: 0.82, to: 1.0, timeline, damping: 18, stiffness: 240))
        panel.run(timeline.keyframes("opacity", [(0, 0.0), (0.16, 1.0), (timeline.holdEnd, 1.0), (timeline.holdEnd + timeline.outro * 0.8, 0.0), (timeline.total, 0.0)]))

        let nubWidth = 9 * scale
        let shell = CGRect(x: (panelSize.width - body.width - nubWidth) / 2, y: panelSize.height - 34 * scale - body.height, width: body.width, height: body.height)
        let line = 3.5 * scale
        let tint = context.text.color.opacity(0.45)
        panel.addSublayer(Layers.shape(CGPath(roundedRect: shell.insetBy(dx: line / 2, dy: line / 2), cornerWidth: 22 * scale, cornerHeight: 22 * scale, transform: nil), stroke: tint, lineWidth: line))
        let nub = CGRect(x: shell.maxX + 3 * scale, y: shell.midY - 17 * scale, width: nubWidth - 3 * scale, height: 34 * scale)
        panel.addSublayer(Layers.shape(CGPath(roundedRect: nub, cornerWidth: 3 * scale, cornerHeight: 3 * scale, transform: nil), fill: tint))

        let inner = shell.insetBy(dx: 10 * scale, dy: 10 * scale)
        let gap = 4.5 * scale
        let cellWidth = (inner.width - gap * CGFloat(segments - 1)) / CGFloat(segments)
        let bay = Layers.container(inner).added(to: panel)
        for index in 0..<segments {
            let frame = CGRect(x: CGFloat(index) * (cellWidth + gap), y: 0, width: cellWidth, height: inner.height)
            let slot = Layers.container(frame)
            slot.backgroundColor = context.text.color.opacity(0.06).cgColor
            slot.cornerRadius = 6 * scale
            bay.addSublayer(slot)

            let fraction = min(max(lit - Double(index), 0), 1)
            guard fraction > 0 else { continue }
            let cell = CALayer()
            cell.anchorPoint = CGPoint(x: 0, y: 0.5)
            cell.position = CGPoint(x: frame.minX, y: frame.midY)
            cell.bounds = CGRect(x: 0, y: 0, width: max(cellWidth * CGFloat(fraction), 3 * scale), height: frame.height)
            cell.cornerRadius = 6 * scale
            cell.backgroundColor = context.theme.color(at: Double(index) / Double(segments - 1)).cgColor
            cell.shadowColor = context.theme.glow.cgColor
            cell.shadowOffset = .zero
            cell.shadowRadius = 8 * scale
            cell.shadowOpacity = 0
            bay.addSublayer(cell)
            let at = start + stagger * Double(index)
            let glow = Float(context.theme.glowStrength * 0.7)
            cell.run(timeline.keyframes("opacity", [(0, 0.0), (at, 0.0), (at + 0.12, 1.0), (timeline.total, 1.0)]))
            cell.run(timeline.keyframes("transform.scale.y", [(0, 0.35), (at, 0.35), (at + 0.16, 1.08), (at + 0.3, 1.0), (timeline.total, 1.0)], easing: .snappy))
            cell.run(timeline.keyframes("shadowOpacity", [(0, 0.0), (at, 0.0), (at + 0.12, 1.0), (at + 0.5, glow), (timeline.total, glow)]))
            if context.event == .lowBattery {
                Motion.pulse(cell, timeline, from: finish, count: 3, low: 0.3)
            }
        }

        let sheenHolder = Layers.container(inner).added(to: panel)
        sheenHolder.masksToBounds = true
        sheenHolder.cornerRadius = 8 * scale
        let sheen = CAGradientLayer()
        sheen.colors = [RGBA(0xFFFFFF, alpha: 0).cgColor, RGBA(0xFFFFFF, alpha: 0.35).cgColor, RGBA(0xFFFFFF, alpha: 0).cgColor]
        sheen.startPoint = CGPoint(x: 0, y: 0.5)
        sheen.endPoint = CGPoint(x: 1, y: 0.5)
        sheen.bounds = CGRect(x: 0, y: 0, width: 70 * scale, height: inner.height * 2)
        sheen.setAffineTransform(CGAffineTransform(rotationAngle: -0.35))
        sheen.position = CGPoint(x: -60 * scale, y: inner.height / 2)
        sheenHolder.addSublayer(sheen)
        let sweep = Double(inner.width + 60 * scale)
        sheen.run(timeline.keyframes("position.x", [(0, Double(-60 * scale)), (finish, Double(-60 * scale)), (finish + 0.75, sweep), (timeline.total, sweep)], easing: .smooth))

        if context.event.isCharging {
            let radius = 16 * scale
            let badge = CALayer()
            badge.bounds = CGRect(x: 0, y: 0, width: radius * 2, height: radius * 2)
            badge.position = CGPoint(x: shell.maxX - 4 * scale, y: shell.maxY - 4 * scale)
            badge.cornerRadius = radius
            badge.masksToBounds = false
            let disc = Layers.gradient(context.theme, frame: badge.bounds, vertical: true)
            disc.cornerRadius = radius
            badge.addSublayer(disc)
            badge.borderWidth = 2.5 * scale
            badge.borderColor = context.theme.background.cgColor
            let glyphRect = CGRect(x: radius - 7 * scale, y: radius - 9 * scale, width: 14 * scale, height: 18 * scale)
            let glyph = context.event == .chargeLimit
                ? Layers.shape(Shapes.check(in: glyphRect.insetBy(dx: -1 * scale, dy: 2 * scale)), stroke: context.theme.background, lineWidth: 2.6 * scale)
                : Layers.shape(Shapes.bolt(in: glyphRect), fill: context.theme.background)
            badge.addSublayer(glyph)
            badge.glow(context.theme, intensity: context.intensity, boost: 0.5)
            panel.addSublayer(badge)
            badge.run(Motion.spring("transform.scale", from: 0.001, to: 1.0, timeline, delay: finish, damping: 12, stiffness: 260))
            badge.run(timeline.keyframes("opacity", [(0, 0.0), (finish - 0.05, 0.0), (finish, 1.0), (timeline.total, 1.0)]))
        }

        stack.position = CGPoint(x: panelSize.width / 2, y: 26 * scale + stack.bounds.height / 2)
        panel.addSublayer(stack)
        Motion.reveal(stack, timeline, at: start)
    }
}
