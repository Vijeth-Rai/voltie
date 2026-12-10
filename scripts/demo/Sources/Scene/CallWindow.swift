import AppKit

final class CallWindow: Animated {
    let layer: CALayer
    private var rings: [CALayer] = []
    private let speakers: [(at: Double, tile: Int)]

    init(frame: CGRect, speakers: [(at: Double, tile: Int)]) {
        self.speakers = speakers
        layer = Layers.container(frame)
        layer.backgroundColor = RGBA(0x141519, alpha: 0.98).cgColor
        layer.cornerRadius = 12
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.75
        layer.borderColor = RGBA(0xFFFFFF, alpha: 0.14).cgColor
        layer.shadowColor = RGBA(0x000000).cgColor
        layer.shadowOpacity = 0.55
        layer.shadowRadius = 30
        layer.shadowOffset = CGSize(width: 0, height: -14)

        for (index, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
            let light = Layers.dot(radius: 6, color: RGBA(UInt32(color)))
            light.position = CGPoint(x: 20 + CGFloat(index) * 20, y: frame.height - 22)
            layer.addSublayer(light)
        }
        let title = Self.text("Weekly sync", size: 13, weight: .semibold, alpha: 0.82)
        title.position = CGPoint(x: frame.width / 2, y: frame.height - 22)
        layer.addSublayer(title)

        let names = ["Maya", "Leo", "Priya", "Sam", "Noor", "You"]
        let hues: [(UInt32, UInt32)] = [(0x2B3A67, 0x4B3F72), (0x1F4D4A, 0x2F6B5E), (0x5A3A2E, 0x7A4E3A), (0x3B2F5C, 0x5C3D6E), (0x24425E, 0x2E5D7A), (0x3A3D45, 0x4A4E58)]
        let columns = 3
        let gap: CGFloat = 10
        let inset: CGFloat = 16
        let area = CGRect(x: inset, y: 76, width: frame.width - inset * 2, height: frame.height - 44 - 82)
        let tileSize = CGSize(width: (area.width - gap * CGFloat(columns - 1)) / CGFloat(columns), height: (area.height - gap) / 2)
        for (index, name) in names.enumerated() {
            let column = CGFloat(index % columns)
            let row = CGFloat(1 - index / columns)
            let origin = CGPoint(x: area.minX + column * (tileSize.width + gap), y: area.minY + row * (tileSize.height + gap))
            let tile = Self.tile(CGRect(origin: origin, size: tileSize), name: name, colors: hues[index])
            layer.addSublayer(tile)
            let ring = Layers.container(tile.frame)
            ring.cornerRadius = 10
            ring.cornerCurve = .continuous
            ring.borderWidth = 2.5
            ring.borderColor = RGBA(0x34C759).cgColor
            ring.opacity = 0
            layer.addSublayer(ring)
            rings.append(ring)
        }
        layer.addSublayer(Self.controls(width: frame.width))
        layer.applyContentsScale(Stage.chromeScale)
    }

    func update(_ time: Double) {
        let active = speakers.last { $0.at <= time }?.tile
        for (index, ring) in rings.enumerated() {
            let pulse = 0.72 + 0.28 * sin(time * 5.1 + Double(index))
            ring.opacity = index == active ? Float(pulse) : 0
        }
    }

    private static func tile(_ frame: CGRect, name: String, colors: (UInt32, UInt32)) -> CALayer {
        let tile = CAGradientLayer()
        tile.frame = frame
        tile.colors = [RGBA(colors.0).cgColor, RGBA(colors.1).cgColor]
        tile.startPoint = CGPoint(x: 0, y: 0)
        tile.endPoint = CGPoint(x: 1, y: 1)
        tile.cornerRadius = 10
        tile.cornerCurve = .continuous
        tile.masksToBounds = true

        let figure = RGBA(0xFFFFFF, alpha: 0.2)
        let head = Layers.dot(radius: frame.height * 0.15, color: figure)
        head.position = CGPoint(x: frame.width / 2, y: frame.height * 0.55)
        tile.addSublayer(head)
        let shoulders = Layers.container(CGRect(x: frame.width / 2 - frame.height * 0.36, y: -frame.height * 0.2, width: frame.height * 0.72, height: frame.height * 0.56))
        shoulders.cornerRadius = frame.height * 0.28
        shoulders.backgroundColor = figure.cgColor
        tile.addSublayer(shoulders)

        let label = text(name, size: 11, weight: .medium, alpha: 0.92)
        let pill = Layers.container(CGRect(x: 8, y: 8, width: label.bounds.width + 14, height: 20))
        pill.cornerRadius = 6
        pill.backgroundColor = RGBA(0x000000, alpha: 0.38).cgColor
        label.position = CGPoint(x: pill.bounds.midX, y: pill.bounds.midY)
        pill.addSublayer(label)
        tile.addSublayer(pill)
        return tile
    }

    private static func controls(width: CGFloat) -> CALayer {
        let bar = Layers.container(CGRect(x: 0, y: 0, width: width, height: 70))
        let glyphs: [CGPath] = [microphone(), camera(), share()]
        let spacing: CGFloat = 54
        let leave = CGSize(width: 76, height: 36)
        let total = spacing * CGFloat(glyphs.count) + leave.width
        var x = width / 2 - total / 2 + 19
        for glyph in glyphs {
            let button = Layers.dot(radius: 19, color: RGBA(0xFFFFFF, alpha: 0.12))
            button.position = CGPoint(x: x, y: 36)
            let icon = Layers.shape(glyph, stroke: RGBA(0xFFFFFF, alpha: 0.9), lineWidth: 1.5)
            icon.lineCap = .round
            icon.lineJoin = .round
            icon.frame = CGRect(x: -11, y: -11, width: 22, height: 22).offsetBy(dx: 19, dy: 19)
            button.addSublayer(icon)
            bar.addSublayer(button)
            x += spacing
        }
        let pill = Layers.container(CGRect(x: x - 19, y: 36 - leave.height / 2, width: leave.width, height: leave.height))
        pill.cornerRadius = leave.height / 2
        pill.backgroundColor = RGBA(0xFF453A).cgColor
        let label = text("Leave", size: 13, weight: .semibold, alpha: 1)
        label.position = CGPoint(x: pill.bounds.midX, y: pill.bounds.midY)
        pill.addSublayer(label)
        bar.addSublayer(pill)
        return bar
    }

    private static func microphone() -> CGPath {
        let path = CGMutablePath()
        path.addRoundedRect(in: CGRect(x: 8, y: 8, width: 6, height: 11), cornerWidth: 3, cornerHeight: 3)
        path.move(to: CGPoint(x: 5, y: 12))
        path.addArc(center: CGPoint(x: 11, y: 12), radius: 6, startAngle: .pi, endAngle: 0, clockwise: false)
        path.move(to: CGPoint(x: 11, y: 6))
        path.addLine(to: CGPoint(x: 11, y: 3))
        return path
    }

    private static func camera() -> CGPath {
        let path = CGMutablePath()
        path.addRoundedRect(in: CGRect(x: 3, y: 6, width: 11, height: 10), cornerWidth: 2.5, cornerHeight: 2.5)
        path.move(to: CGPoint(x: 14, y: 10))
        path.addLine(to: CGPoint(x: 19, y: 7))
        path.addLine(to: CGPoint(x: 19, y: 15))
        path.closeSubpath()
        return path
    }

    private static func share() -> CGPath {
        let path = CGMutablePath()
        path.addRoundedRect(in: CGRect(x: 3, y: 5, width: 16, height: 12), cornerWidth: 2.5, cornerHeight: 2.5)
        path.move(to: CGPoint(x: 11, y: 8))
        path.addLine(to: CGPoint(x: 11, y: 14))
        path.move(to: CGPoint(x: 8.5, y: 11.5))
        path.addLine(to: CGPoint(x: 11, y: 14))
        path.addLine(to: CGPoint(x: 13.5, y: 11.5))
        return path
    }

    private static func text(_ string: String, size: CGFloat, weight: NSFont.Weight, alpha: Double) -> CALayer {
        TextImage(string, font: Typeface.system(size, weight), color: RGBA(0xFFFFFF, alpha: alpha), scale: Stage.chromeScale).layer(scale: Stage.chromeScale)
    }
}
