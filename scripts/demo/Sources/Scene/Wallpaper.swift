import Foundation

struct Wallpaper {
    struct Glow {
        var x: Double
        var y: Double
        var radius: Double
        var color: UInt32
        var strength: Double
    }

    struct Fold {
        var y: Double
        var amplitude: Double
        var frequency: Double
        var phase: Double
        var tilt: Double
        var width: Double
        var color: UInt32
        var light: Double
        var shade: Double
    }

    var base: UInt32
    var glows: [Glow]
    var folds: [Fold]
    var warp = 0.08
    var grain = 0.012
    var vignette = 0.25
    var seed: UInt64 = 1
    var isLight = false
}

extension Wallpaper {
    static let nocturne = Wallpaper(
        base: 0x07081A,
        glows: [
            Glow(x: 0.12, y: 0.82, radius: 0.62, color: 0x3A1CB0, strength: 1.3),
            Glow(x: 0.9, y: 0.22, radius: 0.55, color: 0xB8286F, strength: 1.0),
            Glow(x: 0.58, y: 0.62, radius: 0.42, color: 0x1B2C96, strength: 0.9),
            Glow(x: 0.98, y: 0.95, radius: 0.32, color: 0xFF7A59, strength: 0.6),
            Glow(x: 0.35, y: 0.08, radius: 0.38, color: 0x4E25C8, strength: 0.7),
        ],
        folds: [
            Fold(y: 0.58, amplitude: 0.13, frequency: 2.1, phase: 0.6, tilt: -0.18, width: 0.07, color: 0xF3A6FF, light: 0.22, shade: 0.35),
            Fold(y: 0.76, amplitude: 0.09, frequency: 2.7, phase: 2.2, tilt: -0.1, width: 0.05, color: 0x9DB4FF, light: 0.16, shade: 0.25),
        ],
        seed: 3
    )

    static let tide = Wallpaper(
        base: 0x020A16,
        glows: [
            Glow(x: 0.18, y: 0.25, radius: 0.55, color: 0x0B3F9C, strength: 1.1),
            Glow(x: 0.82, y: 0.78, radius: 0.6, color: 0x0E6C8A, strength: 1.0),
            Glow(x: 0.55, y: 0.45, radius: 0.35, color: 0x1A1670, strength: 0.8),
            Glow(x: 0.92, y: 0.12, radius: 0.28, color: 0x2FB4D6, strength: 0.45),
        ],
        folds: [
            Fold(y: 0.48, amplitude: 0.16, frequency: 1.8, phase: 1.8, tilt: 0.12, width: 0.08, color: 0x7FD8FF, light: 0.18, shade: 0.4),
            Fold(y: 0.66, amplitude: 0.1, frequency: 2.4, phase: 0.4, tilt: 0.08, width: 0.05, color: 0x8FA7FF, light: 0.12, shade: 0.25),
        ],
        seed: 5
    )

    static let daylight = Wallpaper(
        base: 0xEDE6DE,
        glows: [
            Glow(x: 0.1, y: 0.2, radius: 0.55, color: 0xFFC2A1, strength: 1.0),
            Glow(x: 0.8, y: 0.15, radius: 0.5, color: 0xC7B6FF, strength: 1.0),
            Glow(x: 0.62, y: 0.85, radius: 0.55, color: 0xA4D3FF, strength: 1.0),
            Glow(x: 0.2, y: 0.9, radius: 0.4, color: 0xFFE3A0, strength: 0.8),
        ],
        folds: [
            Fold(y: 0.52, amplitude: 0.14, frequency: 2.0, phase: 2.6, tilt: -0.14, width: 0.08, color: 0xFFFFFF, light: 0.3, shade: 0.12),
            Fold(y: 0.7, amplitude: 0.08, frequency: 2.8, phase: 0.9, tilt: -0.06, width: 0.05, color: 0xFFFFFF, light: 0.22, shade: 0.08),
        ],
        vignette: 0.06,
        seed: 7,
        isLight: true
    )

    static let prism = Wallpaper(
        base: 0x100822,
        glows: [
            Glow(x: 0.05, y: 0.75, radius: 0.42, color: 0xFF3D7F, strength: 1.2),
            Glow(x: 0.35, y: 0.95, radius: 0.35, color: 0xFFB23D, strength: 1.0),
            Glow(x: 0.72, y: 0.82, radius: 0.4, color: 0x3DDCFF, strength: 1.1),
            Glow(x: 0.95, y: 0.35, radius: 0.42, color: 0x6A3DFF, strength: 1.2),
            Glow(x: 0.45, y: 0.15, radius: 0.36, color: 0x2BE0A2, strength: 0.8),
            Glow(x: 0.15, y: 0.2, radius: 0.3, color: 0x5B21B6, strength: 1.0),
        ],
        folds: [
            Fold(y: 0.4, amplitude: 0.16, frequency: 2.4, phase: 0.2, tilt: 0.2, width: 0.06, color: 0xFFFFFF, light: 0.2, shade: 0.45),
            Fold(y: 0.6, amplitude: 0.12, frequency: 3.1, phase: 1.7, tilt: 0.1, width: 0.05, color: 0xFFE1F0, light: 0.18, shade: 0.4),
            Fold(y: 0.8, amplitude: 0.1, frequency: 2.2, phase: 3.1, tilt: -0.05, width: 0.05, color: 0xD8F6FF, light: 0.16, shade: 0.35),
        ],
        warp: 0.11,
        seed: 11
    )

    static let abyss = Wallpaper(
        base: 0x050611,
        glows: [
            Glow(x: 0.2, y: 0.7, radius: 0.55, color: 0x2A1B6B, strength: 1.1),
            Glow(x: 0.85, y: 0.3, radius: 0.5, color: 0x12306E, strength: 1.0),
            Glow(x: 0.6, y: 0.9, radius: 0.4, color: 0x5B1650, strength: 0.8),
        ],
        folds: [
            Fold(y: 0.55, amplitude: 0.12, frequency: 1.9, phase: 1.1, tilt: -0.2, width: 0.07, color: 0xB7A4FF, light: 0.12, shade: 0.3),
        ],
        seed: 13
    )

    static let graphite = Wallpaper(
        base: 0x0A0B0E,
        glows: [
            Glow(x: 0.2, y: 0.3, radius: 0.55, color: 0x1D2433, strength: 1.0),
            Glow(x: 0.8, y: 0.75, radius: 0.55, color: 0x2B2838, strength: 1.0),
            Glow(x: 0.55, y: 0.5, radius: 0.3, color: 0x232B3B, strength: 0.6),
        ],
        folds: [
            Fold(y: 0.5, amplitude: 0.15, frequency: 2.0, phase: 0.3, tilt: 0.15, width: 0.07, color: 0xC9D2E6, light: 0.1, shade: 0.35),
            Fold(y: 0.68, amplitude: 0.1, frequency: 2.6, phase: 2.0, tilt: 0.1, width: 0.05, color: 0xC9D2E6, light: 0.07, shade: 0.25),
        ],
        seed: 17
    )

    static let sorbet = Wallpaper(
        base: 0x2A0D1C,
        glows: [
            Glow(x: 0.1, y: 0.3, radius: 0.5, color: 0xFF5F86, strength: 1.1),
            Glow(x: 0.55, y: 0.85, radius: 0.5, color: 0xFF9455, strength: 1.0),
            Glow(x: 0.9, y: 0.55, radius: 0.45, color: 0xB54CFF, strength: 1.0),
            Glow(x: 0.75, y: 0.1, radius: 0.35, color: 0xFFD36E, strength: 0.7),
        ],
        folds: [
            Fold(y: 0.45, amplitude: 0.14, frequency: 2.2, phase: 2.9, tilt: -0.12, width: 0.07, color: 0xFFE4D6, light: 0.2, shade: 0.35),
            Fold(y: 0.7, amplitude: 0.1, frequency: 2.9, phase: 1.3, tilt: -0.04, width: 0.05, color: 0xFFD9F2, light: 0.14, shade: 0.3),
        ],
        seed: 19
    )

    static let lagoon = Wallpaper(
        base: 0x03141A,
        glows: [
            Glow(x: 0.15, y: 0.8, radius: 0.5, color: 0x0E8C92, strength: 1.1),
            Glow(x: 0.7, y: 0.25, radius: 0.5, color: 0x1E5FC8, strength: 1.0),
            Glow(x: 0.95, y: 0.85, radius: 0.35, color: 0x3FD3B0, strength: 0.7),
            Glow(x: 0.4, y: 0.4, radius: 0.3, color: 0x0A3A6B, strength: 0.8),
        ],
        folds: [
            Fold(y: 0.52, amplitude: 0.15, frequency: 2.0, phase: 0.9, tilt: 0.16, width: 0.07, color: 0xBFFFF1, light: 0.15, shade: 0.35),
            Fold(y: 0.72, amplitude: 0.09, frequency: 2.7, phase: 2.4, tilt: 0.06, width: 0.05, color: 0xA9D8FF, light: 0.1, shade: 0.25),
        ],
        seed: 23
    )

    static let night = Wallpaper(
        base: 0x030407,
        glows: [
            Glow(x: 0.5, y: 0.12, radius: 0.55, color: 0x0B2A5C, strength: 0.9),
            Glow(x: 0.15, y: 0.9, radius: 0.45, color: 0x10162E, strength: 0.8),
            Glow(x: 0.88, y: 0.88, radius: 0.4, color: 0x12213F, strength: 0.7),
        ],
        folds: [],
        vignette: 0.35,
        seed: 29
    )
}
