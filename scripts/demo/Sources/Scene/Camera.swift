import QuartzCore

struct Framing {
    var center: CGPoint
    var zoom: CGFloat

    static let full = Framing(center: CGPoint(x: Stage.screen.width / 2, y: Stage.screen.height / 2), zoom: 1)

    static func on(_ x: CGFloat, _ y: CGFloat, zoom: CGFloat) -> Framing {
        Framing(center: CGPoint(x: x, y: y), zoom: zoom)
    }

    var clamped: Framing {
        let zoom = max(self.zoom, 1)
        let halfWidth = Stage.screen.width / zoom / 2
        let halfHeight = Stage.screen.height / zoom / 2
        return Framing(
            center: CGPoint(
                x: min(max(center.x, halfWidth), Stage.screen.width - halfWidth),
                y: min(max(center.y, halfHeight), Stage.screen.height - halfHeight)
            ),
            zoom: zoom
        )
    }
}

struct Camera {
    struct Key {
        let time: Double
        let framing: Framing
        let curve: Curve
    }

    let keys: [Key]

    init(_ keys: [(Double, Framing, Curve)]) {
        self.keys = keys.map { Key(time: $0.0, framing: $0.1, curve: $0.2) }
    }

    init(still framing: Framing) {
        self.init([(0, framing, .linear)])
    }

    static func push(from start: Framing, to end: Framing, over duration: Double) -> Camera {
        Camera([(0, start, .linear), (duration, end, .drift)])
    }

    var maxZoom: CGFloat {
        keys.map(\.framing.zoom).max() ?? 1
    }

    func framing(at time: Double) -> Framing {
        guard let first = keys.first else { return .full }
        guard time > first.time else { return first.framing.clamped }
        for (from, to) in zip(keys, keys.dropFirst()) where time < to.time {
            let amount = to.curve(progress(time, from: from.time, over: to.time - from.time))
            let a = from.framing.clamped
            let b = to.framing.clamped
            let zoom = exp(lerp(log(Double(a.zoom)), log(Double(b.zoom)), amount))
            return Framing(
                center: CGPoint(x: lerp(a.center.x, b.center.x, amount), y: lerp(a.center.y, b.center.y, amount)),
                zoom: CGFloat(zoom)
            ).clamped
        }
        return keys.last!.framing.clamped
    }

    static func apply(_ framing: Framing, to layer: CALayer) {
        let scale = Stage.pointScale * framing.zoom
        layer.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        layer.position = CGPoint(x: Stage.frame.width / 2 - scale * framing.center.x, y: Stage.frame.height / 2 - scale * framing.center.y)
    }
}
