import Foundation

struct Curve {
    let x1: Double
    let y1: Double
    let x2: Double
    let y2: Double

    init(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) {
        self.x1 = x1
        self.y1 = y1
        self.x2 = x2
        self.y2 = y2
    }

    static let linear = Curve(0, 0, 1, 1)
    static let reveal = Curve(0.16, 1, 0.3, 1)
    static let glide = Curve(0.65, 0, 0.35, 1)
    static let settle = Curve(0.22, 0.75, 0.25, 1)
    static let drift = Curve(0.33, 0, 0.67, 1)
    static let exit = Curve(0.55, 0, 0.8, 0.3)

    func callAsFunction(_ x: Double) -> Double {
        let x = min(max(x, 0), 1)
        guard x > 0, x < 1 else { return x }
        var low = 0.0
        var high = 1.0
        var t = x
        for _ in 0..<28 {
            t = (low + high) / 2
            if bezier(t, x1, x2) < x { low = t } else { high = t }
        }
        return bezier(t, y1, y2)
    }

    private func bezier(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
    }
}

func progress(_ time: Double, from start: Double, over duration: Double) -> Double {
    min(max((time - start) / max(duration, 0.0001), 0), 1)
}

func lerp(_ a: Double, _ b: Double, _ amount: Double) -> Double {
    a + (b - a) * amount
}

func lerp(_ a: CGFloat, _ b: CGFloat, _ amount: Double) -> CGFloat {
    a + (b - a) * CGFloat(amount)
}
