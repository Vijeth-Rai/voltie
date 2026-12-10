import AppKit

final class MenuBar {
    let layer: CALayer
    let batteryFrame: CGRect
    private let batteryFill = CALayer()
    private let batteryBolt: CAShapeLayer
    private let fillWidth: CGFloat = 17

    init(voltie: Bool, menus: Bool) {
        let height = Stage.menuBarHeight
        let width = Stage.screen.width
        layer = Layers.container(CGRect(x: 0, y: Stage.screen.height - height, width: width, height: height))
        let tint = CAGradientLayer()
        tint.frame = layer.bounds
        tint.colors = [RGBA(0x000000, alpha: 0.16).cgColor, RGBA(0x000000, alpha: 0.3).cgColor]
        layer.addSublayer(tint)

        let midY = height / 2
        var x: CGFloat = 20
        let titles: [String] = menus ? ["Finder", "File", "Edit", "View", "Go", "Window", "Help"] : []
        for (index, title) in titles.enumerated() {
            let item = Self.text(title, weight: index == 0 ? .bold : .regular)
            item.position = CGPoint(x: x + item.bounds.width / 2, y: midY)
            layer.addSublayer(item)
            x += item.bounds.width + 19
        }

        var right = width - 16
        let clock = Self.text("Thu Dec 10  9:41", weight: .regular)
        clock.position = CGPoint(x: right - clock.bounds.width / 2, y: midY)
        layer.addSublayer(clock)
        right -= clock.bounds.width + 20

        let control = Self.controlCenter()
        control.position = CGPoint(x: right - 8, y: midY)
        layer.addSublayer(control)
        right -= 36

        let wifi = Self.wifi()
        wifi.position = CGPoint(x: right - 8, y: midY - 1)
        layer.addSublayer(wifi)
        right -= 40

        let battery = Layers.container(CGRect(x: right - 26, y: midY - 6, width: 26, height: 12))
        batteryFrame = battery.frame.offsetBy(dx: 0, dy: layer.frame.minY)
        let body = Layers.shape(CGPath(roundedRect: CGRect(x: 0.5, y: 0.5, width: 22, height: 11), cornerWidth: 3.2, cornerHeight: 3.2, transform: nil), stroke: RGBA(0xFFFFFF, alpha: 0.55), lineWidth: 1)
        battery.addSublayer(body)
        battery.addSublayer(Layers.shape(CGPath(roundedRect: CGRect(x: 24, y: 4, width: 1.6, height: 4), cornerWidth: 0.8, cornerHeight: 0.8, transform: nil), fill: RGBA(0xFFFFFF, alpha: 0.55)))
        batteryFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        batteryFill.position = CGPoint(x: 2.5, y: 6)
        batteryFill.bounds = CGRect(x: 0, y: 0, width: fillWidth, height: 7)
        batteryFill.cornerRadius = 1.6
        battery.addSublayer(batteryFill)
        batteryBolt = Layers.shape(Shapes.bolt(in: CGRect(x: 7.5, y: 0.5, width: 8, height: 11)), fill: RGBA(0xFFFFFF), stroke: RGBA(0x000000, alpha: 0.55), lineWidth: 0.9)
        battery.addSublayer(batteryBolt)
        layer.addSublayer(battery)
        right -= 48

        if voltie {
            let icon = Layers.shape(Shapes.bolt(in: CGRect(x: 0, y: 0, width: 11, height: 15)), fill: RGBA(0xFFFFFF, alpha: 0.95))
            icon.frame = CGRect(x: right - 11, y: midY - 7.5, width: 11, height: 15)
            layer.addSublayer(icon)
        }

        setBattery(level: 0.8, charging: false)
        layer.applyContentsScale(Stage.chromeScale)
    }

    func setBattery(level: Double, charging: Bool) {
        batteryFill.bounds.size.width = max(fillWidth * CGFloat(level), 2)
        let low = level <= 0.2 && !charging
        batteryFill.backgroundColor = (low ? RGBA(0xFF453A) : RGBA(0xFFFFFF, alpha: 0.95)).cgColor
        batteryBolt.isHidden = !charging
    }

    private static func text(_ string: String, weight: NSFont.Weight) -> CALayer {
        TextImage(string, font: Typeface.system(13, weight), color: RGBA(0xFFFFFF, alpha: 0.94), scale: Stage.chromeScale).layer(scale: Stage.chromeScale)
    }

    private static func wifi() -> CALayer {
        let holder = Layers.container(CGRect(x: 0, y: 0, width: 16, height: 12))
        let origin = CGPoint(x: 8, y: 0.5)
        for radius in [4.5, 8.0, 11.5] as [CGFloat] {
            let arc = Layers.shape(Shapes.arc(center: origin, radius: radius, from: .pi * 0.27, sweep: .pi * 0.46), stroke: RGBA(0xFFFFFF, alpha: 0.95), lineWidth: 1.9)
            holder.addSublayer(arc)
        }
        let dot = Layers.dot(radius: 1.4, color: RGBA(0xFFFFFF, alpha: 0.95))
        dot.position = CGPoint(x: 8, y: 1.6)
        holder.addSublayer(dot)
        return holder
    }

    private static func controlCenter() -> CALayer {
        let holder = Layers.container(CGRect(x: 0, y: 0, width: 16, height: 13))
        for (row, knob) in [(0, 11.0), (1, 5.0)] as [(Int, CGFloat)] {
            let y = CGFloat(row) * 7 + 0.5
            holder.addSublayer(Layers.shape(CGPath(roundedRect: CGRect(x: 0.5, y: y, width: 15, height: 5.6), cornerWidth: 2.8, cornerHeight: 2.8, transform: nil), stroke: RGBA(0xFFFFFF, alpha: 0.92), lineWidth: 1.1))
            let dot = Layers.dot(radius: 1.6, color: RGBA(0xFFFFFF, alpha: 0.95))
            dot.position = CGPoint(x: knob, y: y + 2.8)
            holder.addSublayer(dot)
        }
        return holder
    }
}
