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
        gradient: [RGBA(0x0066FF), RGBA(0x00C2FF), RGBA(0x7CF3FF)],
        background: RGBA(0x07121F, alpha: 0.92),
        glow: RGBA(0x1FA8FF),
        glowRadius: 18,
        glowStrength: 0.8
    )

    static let ember = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000002")!,
        name: "Ember",
        gradient: [RGBA(0xFF3D00), RGBA(0xFF8A00), RGBA(0xFFD166)],
        background: RGBA(0x1A0A05, alpha: 0.92),
        glow: RGBA(0xFF5A1F),
        glowRadius: 20,
        glowStrength: 0.85
    )

    static let mint = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000003")!,
        name: "Mint",
        gradient: [RGBA(0x00C896), RGBA(0x5CF2B4), RGBA(0xC7FFE6)],
        background: RGBA(0x04140F, alpha: 0.92),
        glow: RGBA(0x2EE6A6),
        glowRadius: 16,
        glowStrength: 0.75
    )

    static let graphite = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000004")!,
        name: "Graphite",
        gradient: [RGBA(0x8E9AAF), RGBA(0xD5DBE5), RGBA(0xFFFFFF)],
        background: RGBA(0x111214, alpha: 0.94),
        glow: RGBA(0xB8C2D3),
        glowRadius: 12,
        glowStrength: 0.5
    )

    static let volt = Theme(
        id: UUID(uuidString: "0CEA0000-0000-4000-8000-000000000005")!,
        name: "Volt",
        gradient: [RGBA(0x7CFF00), RGBA(0xD4FF1F), RGBA(0xFFF36B)],
        background: RGBA(0x0D1003, alpha: 0.92),
        glow: RGBA(0xB6FF1A),
        glowRadius: 22,
        glowStrength: 0.85
    )

    static let presets = [ocean, ember, mint, graphite, volt]
}
