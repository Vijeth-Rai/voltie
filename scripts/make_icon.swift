import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Voltie/Resources/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func render(_ pixels: Int) -> Data {
    let size = CGFloat(pixels)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let inset = size * 0.1
    let tile = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let shape = CGPath(roundedRect: tile, cornerWidth: tile.width * 0.225, cornerHeight: tile.width * 0.225, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.01), blur: size * 0.03, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    ctx.addPath(shape)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    let space = CGColorSpaceCreateDeviceRGB()
    let background = CGGradient(colorsSpace: space, colors: [
        NSColor(srgbRed: 0.03, green: 0.07, blue: 0.14, alpha: 1).cgColor,
        NSColor(srgbRed: 0.02, green: 0.16, blue: 0.30, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 0, y: tile.minY), end: CGPoint(x: 0, y: tile.maxY), options: [])

    let center = CGPoint(x: tile.midX, y: tile.midY)
    let radius = tile.width * 0.3
    ctx.setLineWidth(tile.width * 0.055)
    ctx.setLineCap(.round)
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.1).cgColor)
    ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.strokePath()

    let arc = CGMutablePath()
    arc.addArc(center: center, radius: radius, startAngle: .pi / 2, endAngle: .pi / 2 - .pi * 1.5, clockwise: true)
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: size * 0.04, color: NSColor(srgbRed: 0.1, green: 0.66, blue: 1, alpha: 0.9).cgColor)
    ctx.addPath(arc.copy(strokingWithWidth: tile.width * 0.055, lineCap: .round, lineJoin: .round, miterLimit: 1))
    ctx.clip()
    let ring = CGGradient(colorsSpace: space, colors: [
        NSColor(srgbRed: 0.0, green: 0.4, blue: 1, alpha: 1).cgColor,
        NSColor(srgbRed: 0.49, green: 0.95, blue: 1, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(ring, start: CGPoint(x: tile.minX, y: tile.minY), end: CGPoint(x: tile.maxX, y: tile.maxY), options: [])
    ctx.restoreGState()

    let bolt: [(CGFloat, CGFloat)] = [(0.62, 1.0), (0.16, 0.44), (0.46, 0.44), (0.36, 0.0), (0.84, 0.58), (0.54, 0.58)]
    let boltRect = CGRect(x: center.x - radius * 0.62, y: center.y - radius * 0.78, width: radius * 1.24, height: radius * 1.56)
    let boltPath = CGMutablePath()
    boltPath.addLines(between: bolt.map { CGPoint(x: boltRect.minX + $0.0 * boltRect.width, y: boltRect.minY + $0.1 * boltRect.height) })
    boltPath.closeSubpath()
    ctx.setShadow(offset: .zero, blur: size * 0.05, color: NSColor(srgbRed: 0.49, green: 0.95, blue: 1, alpha: 0.8).cgColor)
    ctx.addPath(boltPath)
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try render(points * scale).write(to: output.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["version": 1, "author": "xcode"]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys]).write(to: output.appendingPathComponent("Contents.json"))
print("wrote \(output.path)")
