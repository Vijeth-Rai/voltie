import AppKit

enum WallpaperPainter {
    static func paint(_ wallpaper: Wallpaper, scale: CGFloat) -> CGImage {
        let width = Int(Stage.screen.width * scale)
        let height = Int(Stage.screen.height * scale)
        let aspect = Double(width) / Double(height)
        var pixels = [UInt16](repeating: 0, count: width * height * 4)
        var random = SeededRandom(seed: wallpaper.seed)
        let phases = (0..<4).map { _ in random.next(0...(2 * Double.pi)) }
        let base = Linear(hex: wallpaper.base).lab
        let glows = wallpaper.glows.map { ($0, Linear(hex: $0.color).lab) }
        let folds = wallpaper.folds.map { ($0, Linear(hex: $0.color)) }

        pixels.withUnsafeMutableBufferPointer { buffer in
            let output = buffer
            DispatchQueue.concurrentPerform(iterations: height) { row in
                var noise = SeededRandom(seed: wallpaper.seed &* 7919 &+ UInt64(row))
                let v0 = Double(row) / Double(height - 1)
                for column in 0..<width {
                    let u0 = Double(column) / Double(width - 1) * aspect
                    let u = u0 + wallpaper.warp * sin(2.2 * v0 + 1.4 * sin(1.6 * u0 + phases[0]) + phases[1])
                    let v = v0 + wallpaper.warp * sin(1.8 * u0 + 1.2 * sin(2.1 * v0 + phases[2]) + phases[3])

                    var mixed = base
                    var total = 1.0
                    for (glow, lab) in glows {
                        let dx = u - glow.x * aspect
                        let dy = v - glow.y
                        let weight = glow.strength * exp(-(dx * dx + dy * dy) / (glow.radius * glow.radius))
                        mixed = mixed + lab * weight
                        total += weight
                    }
                    var color = (mixed * (1 / total)).linear

                    for (fold, tint) in folds {
                        let curve = fold.y + fold.amplitude * sin(fold.frequency * u + fold.phase) + fold.tilt * (u - aspect / 2)
                        let d = (v - curve) / fold.width
                        let light = d > 0 ? exp(-d * d * 3) : exp(-d * d * 0.5)
                        let shadeDistance = (d - 1.1) / 0.7
                        let shade = exp(-shadeDistance * shadeDistance) * fold.shade
                        let lift = light * fold.light
                        color = Linear(
                            r: color.r * (1 - shade) + tint.r * lift,
                            g: color.g * (1 - shade) + tint.g * lift,
                            b: color.b * (1 - shade) + tint.b * lift
                        )
                    }

                    let cx = u0 / aspect - 0.5
                    let cy = v0 - 0.5
                    let falloff = 1 - wallpaper.vignette * min((cx * cx + cy * cy) * 2.2, 1)
                    let encoded = Linear(r: color.r * falloff, g: color.g * falloff, b: color.b * falloff).encoded
                    let grain = (noise.next() + noise.next() + noise.next() - 1.5) * wallpaper.grain
                    let index = (row * width + column) * 4
                    output[index] = quantize(encoded.0 + grain)
                    output[index + 1] = quantize(encoded.1 + grain)
                    output[index + 2] = quantize(encoded.2 + grain)
                    output[index + 3] = 0xFFFF
                }
            }
        }

        let data = pixels.withUnsafeBufferPointer { Data(buffer: $0) }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 16,
            bitsPerPixel: 64,
            bytesPerRow: width * 8,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder16Little.rawValue),
            provider: CGDataProvider(data: data as CFData)!,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )!
    }

    private static func quantize(_ value: Double) -> UInt16 {
        UInt16(min(max(value, 0), 1) * 65535)
    }
}
