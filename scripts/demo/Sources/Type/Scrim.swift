import QuartzCore

enum Scrim {
    static func radial(center: CGPoint, size: CGSize, strength: Double) -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.colors = [RGBA(0x000000, alpha: strength).cgColor, RGBA(0x000000, alpha: strength * 0.5).cgColor, RGBA(0x000000, alpha: 0).cgColor]
        layer.locations = [0, 0.5, 1]
        layer.startPoint = CGPoint(x: 0.5, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 1)
        layer.bounds = CGRect(origin: .zero, size: size)
        layer.position = CGPoint(x: center.x, y: Stage.frame.height - center.y)
        return layer
    }

    static func edge(left: Bool, width: CGFloat, strength: Double) -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.colors = [RGBA(0x000000, alpha: strength).cgColor, RGBA(0x000000, alpha: strength * 0.45).cgColor, RGBA(0x000000, alpha: 0).cgColor]
        layer.locations = [0, 0.45, 1]
        layer.startPoint = CGPoint(x: left ? 0 : 1, y: 0.5)
        layer.endPoint = CGPoint(x: left ? 1 : 0, y: 0.5)
        layer.frame = CGRect(x: left ? 0 : Stage.frame.width - width, y: 0, width: width, height: Stage.frame.height)
        return layer
    }
}
