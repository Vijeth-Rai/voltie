import Foundation

struct Theme: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var gradient: [RGBA]
    var background: RGBA
    var glow: RGBA
    var glowRadius: Double
    var glowStrength: Double

    func color(at position: Double) -> RGBA {
        guard gradient.count > 1 else { return gradient.first ?? glow }
        let scaled = min(max(position, 0), 1) * Double(gradient.count - 1)
        let index = min(Int(scaled), gradient.count - 2)
        return gradient[index].mix(gradient[index + 1], scaled - Double(index))
    }

    func copy(named name: String) -> Theme {
        var theme = self
        theme.id = UUID()
        theme.name = name
        return theme
    }
}

extension Theme {
    static let ocean = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000001")!,
        name: "Ocean",
        gradient: [RGBA(0x0A5CFF), RGBA(0x19B4FF), RGBA(0x8EF0FF)],
        background: RGBA(0x03070D, alpha: 0.96),
        glow: RGBA(0x1E9BFF),
        glowRadius: 20,
        glowStrength: 0.75
    )

    static let ember = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000002")!,
        name: "Ember",
        gradient: [RGBA(0xFF3B1F), RGBA(0xFF8A1F), RGBA(0xFFD36B)],
        background: RGBA(0x0D0503, alpha: 0.96),
        glow: RGBA(0xFF5A2A),
        glowRadius: 22,
        glowStrength: 0.8
    )

    static let mint = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000003")!,
        name: "Mint",
        gradient: [RGBA(0x00B386), RGBA(0x3DE8B0), RGBA(0xC9FFE9)],
        background: RGBA(0x020A07, alpha: 0.96),
        glow: RGBA(0x2BE0A2),
        glowRadius: 18,
        glowStrength: 0.75
    )

    static let graphite = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000004")!,
        name: "Graphite",
        gradient: [RGBA(0x7D8799), RGBA(0xC9D0DB), RGBA(0xFFFFFF)],
        background: RGBA(0x08090B, alpha: 0.96),
        glow: RGBA(0xAEB8C8),
        glowRadius: 14,
        glowStrength: 0.45
    )

    static let volt = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000005")!,
        name: "Volt",
        gradient: [RGBA(0x6BFF1A), RGBA(0xCCFF33), RGBA(0xFFF27A)],
        background: RGBA(0x070901, alpha: 0.96),
        glow: RGBA(0xA8FF1F),
        glowRadius: 22,
        glowStrength: 0.8
    )

    static let dusk = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000006")!,
        name: "Dusk",
        gradient: [RGBA(0x6A3DE8), RGBA(0xE0559B), RGBA(0xFF9F5A)],
        background: RGBA(0x0B0612, alpha: 0.96),
        glow: RGBA(0xC04BD8),
        glowRadius: 22,
        glowStrength: 0.75
    )

    static let rose = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000007")!,
        name: "Rose",
        gradient: [RGBA(0xFF4F7E), RGBA(0xFF94B2), RGBA(0xFFE1EA)],
        background: RGBA(0x12060A, alpha: 0.96),
        glow: RGBA(0xFF6F98),
        glowRadius: 18,
        glowStrength: 0.7
    )

    static let glacier = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000008")!,
        name: "Glacier",
        gradient: [RGBA(0x6FC8FF), RGBA(0xC2ECFF), RGBA(0xFFFFFF)],
        background: RGBA(0x050B10, alpha: 0.96),
        glow: RGBA(0x9EDCFF),
        glowRadius: 18,
        glowStrength: 0.6
    )

    static let solar = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000009")!,
        name: "Solar",
        gradient: [RGBA(0xFF8A00), RGBA(0xFFC300), RGBA(0xFFF1A8)],
        background: RGBA(0x110A00, alpha: 0.96),
        glow: RGBA(0xFFB000),
        glowRadius: 22,
        glowStrength: 0.75
    )

    static let neon = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-00000000000A")!,
        name: "Neon",
        gradient: [RGBA(0xFF2BD6), RGBA(0x8B5CFF), RGBA(0x00E5FF)],
        background: RGBA(0x07030F, alpha: 0.96),
        glow: RGBA(0xB84DFF),
        glowRadius: 24,
        glowStrength: 0.8
    )

    static let presets = [ocean, ember, mint, graphite, volt, dusk, rose, glacier, solar, neon]
}
