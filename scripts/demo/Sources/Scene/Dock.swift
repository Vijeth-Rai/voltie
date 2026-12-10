import AppKit

enum Dock {
    private static let icons: [(UInt32, UInt32, Glyph)] = [
        (0x5AC8FA, 0x0A6CFF, .ring),
        (0xFFD60A, 0xFF9F0A, .grid),
        (0x34C759, 0x0E9F6E, .wave),
        (0xFF6482, 0xD9264F, .play),
        (0xBF8CFF, 0x6E3CF0, .spark),
        (0x64D2FF, 0x1E8FE0, .bubble),
        (0xFFB86B, 0xF0603C, .bars),
        (0x8E8E93, 0x48484A, .gear),
    ]

    private enum Glyph {
        case ring, grid, wave, play, spark, bubble, bars, gear
    }

    static func make() -> CALayer {
        let tile: CGFloat = 44
        let gap: CGFloat = 9
        let pad: CGFloat = 8
        let count = CGFloat(icons.count)
        let width = pad * 2 + tile * count + gap * (count - 1)
        let shelf = Layers.container(CGRect(x: (Stage.screen.width - width) / 2, y: 5, width: width, height: tile + pad * 2))
        shelf.cornerRadius = 19
        shelf.backgroundColor = RGBA(0xFFFFFF, alpha: 0.13).cgColor
        shelf.borderColor = RGBA(0xFFFFFF, alpha: 0.24).cgColor
        shelf.borderWidth = 0.75
        shelf.shadowColor = RGBA(0x000000).cgColor
        shelf.shadowOpacity = 0.25
        shelf.shadowRadius = 14
        shelf.shadowOffset = CGSize(width: 0, height: -4)

        for (index, icon) in icons.enumerated() {
            let frame = CGRect(x: pad + CGFloat(index) * (tile + gap), y: pad, width: tile, height: tile)
            let body = CAGradientLayer()
            body.frame = frame
            body.colors = [RGBA(icon.0).cgColor, RGBA(icon.1).cgColor]
            body.startPoint = CGPoint(x: 0.5, y: 1)
            body.endPoint = CGPoint(x: 0.5, y: 0)
            body.cornerRadius = tile * 0.225
            body.cornerCurve = .continuous
            shelf.addSublayer(body)
            let glyph = Self.glyph(icon.2, in: CGRect(x: 0, y: 0, width: tile, height: tile))
            body.addSublayer(glyph)
            if [0, 2, 5].contains(index) {
                let dot = Layers.dot(radius: 1.6, color: RGBA(0xFFFFFF, alpha: 0.7))
                dot.position = CGPoint(x: frame.midX, y: 3.5)
                shelf.addSublayer(dot)
            }
        }
        shelf.applyContentsScale(Stage.chromeScale)
        return shelf
    }

    private static func glyph(_ glyph: Glyph, in rect: CGRect) -> CALayer {
        let white = RGBA(0xFFFFFF, alpha: 0.95)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        switch glyph {
        case .ring:
            let ring = Layers.shape(Shapes.ring(center: center, radius: 12), stroke: white, lineWidth: 3)
            let needle = Layers.shape(Shapes.polyline([CGPoint(x: center.x - 5, y: center.y - 5), CGPoint(x: center.x + 6, y: center.y + 6)]), stroke: white, lineWidth: 2.4)
            ring.addSublayer(needle)
            return ring
        case .grid:
            let path = CGMutablePath()
            for row in 0..<2 {
                for column in 0..<2 {
                    path.addRoundedRect(in: CGRect(x: center.x - 11 + CGFloat(column) * 12, y: center.y - 11 + CGFloat(row) * 12, width: 10, height: 10), cornerWidth: 2.5, cornerHeight: 2.5)
                }
            }
            return Layers.shape(path, fill: white)
        case .wave:
            let points = (0...24).map { step -> CGPoint in
                let x = CGFloat(step) / 24
                return CGPoint(x: center.x - 13 + x * 26, y: center.y + 6 * CGFloat(sin(Double(x) * 2 * .pi)))
            }
            return Layers.shape(Shapes.polyline(points), stroke: white, lineWidth: 3)
        case .play:
            let path = CGMutablePath()
            path.addLines(between: [CGPoint(x: center.x - 6, y: center.y - 9), CGPoint(x: center.x + 10, y: center.y), CGPoint(x: center.x - 6, y: center.y + 9)])
            path.closeSubpath()
            return Layers.shape(path, fill: white)
        case .spark:
            let path = CGMutablePath()
            let points = (0..<8).map { index -> CGPoint in
                let radius: CGFloat = index % 2 == 0 ? 13 : 4
                return Shapes.point(center, radius, Double.pi / 2 + Double(index) * .pi / 4)
            }
            path.addLines(between: points)
            path.closeSubpath()
            return Layers.shape(path, fill: white)
        case .bubble:
            let path = CGMutablePath()
            path.addRoundedRect(in: CGRect(x: center.x - 12, y: center.y - 7, width: 24, height: 17), cornerWidth: 7, cornerHeight: 7)
            path.addLines(between: [CGPoint(x: center.x - 6, y: center.y - 6), CGPoint(x: center.x - 9, y: center.y - 12), CGPoint(x: center.x, y: center.y - 6)])
            return Layers.shape(path, fill: white)
        case .bars:
            let path = CGMutablePath()
            for (index, height) in ([10, 18, 13] as [CGFloat]).enumerated() {
                path.addRoundedRect(in: CGRect(x: center.x - 11 + CGFloat(index) * 8, y: center.y - 9, width: 6, height: height), cornerWidth: 2, cornerHeight: 2)
            }
            return Layers.shape(path, fill: white)
        case .gear:
            let ring = Layers.shape(Shapes.ring(center: center, radius: 9), stroke: white, lineWidth: 4)
            for index in 0..<8 {
                let angle = Double(index) * .pi / 4
                let tooth = Layers.shape(Shapes.polyline([Shapes.point(center, 10, angle), Shapes.point(center, 14, angle)]), stroke: white, lineWidth: 4)
                tooth.lineCap = .butt
                ring.addSublayer(tooth)
            }
            return ring
        }
    }
}
