import AppKit
import CoreText

struct TextImage {
    let image: CGImage
    let size: CGSize
    let padding: CGFloat
    let descent: CGFloat

    init(_ string: String, font: NSFont, color: RGBA, kern: CGFloat = 0, scale: CGFloat, padding: CGFloat = 0) {
        let attributed = NSAttributedString(string: string, attributes: [
            .font: font,
            .foregroundColor: color.nsColor,
            .kern: kern,
        ])
        let line = CTLineCreateWithAttributedString(attributed)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading)) - kern
        let size = CGSize(width: ceil(width) + padding * 2, height: ceil(ascent + descent) + padding * 2)
        let context = CGContext(
            data: nil,
            width: Int((size.width * scale).rounded(.up)),
            height: Int((size.height * scale).rounded(.up)),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.scaleBy(x: scale, y: scale)
        context.setAllowsFontSmoothing(false)
        context.textPosition = CGPoint(x: padding, y: padding + descent)
        CTLineDraw(line, context)
        image = context.makeImage()!
        self.size = size
        self.padding = padding
        self.descent = descent
    }

    var textWidth: CGFloat { size.width - padding * 2 }

    func layer(scale: CGFloat) -> CALayer {
        let layer = CALayer()
        layer.bounds = CGRect(origin: .zero, size: size)
        layer.contents = image
        layer.contentsScale = scale
        return layer
    }
}

enum Typeface {
    static func system(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
        .systemFont(ofSize: size, weight: weight)
    }
}
