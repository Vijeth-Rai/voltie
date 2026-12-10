import AppKit

final class Headline {
    enum Align {
        case left
        case center
    }

    struct Timing {
        var enter: Double
        var exit: Double? = nil
        var stagger = 0.055
        var length = 0.8
        var rise: CGFloat = 26
        var blur = 14.0
    }

    let layer = CALayer.sized()
    private var words: [(layer: CALayer, position: CGPoint)] = []
    private let timing: Timing

    init(_ lines: [String], font: NSFont, color: RGBA, kern: CGFloat, leading: CGFloat, anchor: CGPoint, align: Align = .left, timing: Timing, shadow: Double = 0.35) {
        self.timing = timing
        let scale = Stage.supersample
        let space = TextImage(" ", font: font, color: color, kern: kern, scale: 1).textWidth + kern
        let pad: CGFloat = 40
        for (row, line) in lines.enumerated() {
            let images = line.split(separator: " ").map { TextImage(String($0), font: font, color: color, kern: kern, scale: scale, padding: pad) }
            let width = images.map(\.textWidth).reduce(0, +) + space * CGFloat(max(images.count - 1, 0))
            var x = align == .left ? anchor.x : anchor.x - width / 2
            let baseline = Stage.frame.height - anchor.y - font.ascender - CGFloat(row) * leading
            for image in images {
                let glyphs = image.layer(scale: scale)
                glyphs.position = CGPoint(x: image.size.width / 2, y: image.size.height / 2)
                if shadow > 0 {
                    glyphs.shadowColor = CGColor(gray: 0, alpha: 1)
                    glyphs.shadowOpacity = Float(shadow)
                    glyphs.shadowRadius = font.pointSize * 0.28
                    glyphs.shadowOffset = CGSize(width: 0, height: -font.pointSize * 0.04)
                }
                let word = CALayer()
                word.bounds = glyphs.bounds
                word.backgroundColor = CGColor(gray: 0, alpha: 0.002)
                word.addSublayer(glyphs)
                let position = CGPoint(x: x - pad + image.size.width / 2, y: baseline - image.descent - pad + image.size.height / 2)
                word.position = position
                layer.addSublayer(word)
                words.append((word, position))
                x += image.textWidth + space
            }
        }
    }

    func presence(at time: Double) -> Double {
        let shown = Curve.drift(progress(time, from: timing.enter - 0.1, over: 0.5))
        let gone = timing.exit.map { Curve.drift(progress(time, from: $0, over: 0.45)) } ?? 0
        return shown * (1 - gone)
    }

    func update(_ time: Double) {
        for (index, word) in words.enumerated() {
            let shown = Curve.reveal(progress(time, from: timing.enter + Double(index) * timing.stagger, over: timing.length))
            let fade = min(progress(time, from: timing.enter + Double(index) * timing.stagger, over: timing.length * 0.45), 1)
            let gone = timing.exit.map { Curve.exit(progress(time, from: $0 + Double(index) * 0.018, over: 0.38)) } ?? 0
            word.layer.opacity = Float(fade * (1 - gone))
            word.layer.position = CGPoint(x: word.position.x, y: word.position.y - timing.rise * CGFloat(1 - shown) + timing.rise * 0.6 * CGFloat(gone))
            word.layer.setBlur(timing.blur * (1 - shown) + 10 * gone)
            word.layer.isHidden = fade <= 0 || gone >= 1
        }
    }
}
