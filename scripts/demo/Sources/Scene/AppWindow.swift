import AppKit

enum AppWindow {
    enum Kind {
        case editor
        case notes
    }

    static func make(_ kind: Kind, frame: CGRect, seed: UInt64) -> CALayer {
        let dark = kind == .editor
        let window = Layers.container(frame)
        window.backgroundColor = (dark ? RGBA(0x1C1D22, alpha: 0.97) : RGBA(0xFBFAF8, alpha: 0.98)).cgColor
        window.cornerRadius = 12
        window.cornerCurve = .continuous
        window.borderWidth = 0.75
        window.borderColor = (dark ? RGBA(0xFFFFFF, alpha: 0.14) : RGBA(0x000000, alpha: 0.12)).cgColor
        window.shadowColor = RGBA(0x000000).cgColor
        window.shadowOpacity = dark ? 0.55 : 0.3
        window.shadowRadius = 26
        window.shadowOffset = CGSize(width: 0, height: -12)

        let sidebarWidth: CGFloat = dark ? 168 : 190
        let sidebar = Layers.container(CGRect(x: 0, y: 0, width: sidebarWidth, height: frame.height))
        sidebar.backgroundColor = (dark ? RGBA(0x16171B) : RGBA(0xEFEDEA)).cgColor
        sidebar.cornerRadius = 12
        sidebar.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        window.addSublayer(sidebar)

        for (index, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
            let light = Layers.dot(radius: 6, color: RGBA(UInt32(color)))
            light.position = CGPoint(x: 20 + CGFloat(index) * 20, y: frame.height - 18)
            window.addSublayer(light)
        }

        var random = SeededRandom(seed: seed)
        let muted = dark ? RGBA(0xFFFFFF, alpha: 0.16) : RGBA(0x3C3C43, alpha: 0.18)
        for row in 0..<9 {
            let y = frame.height - 62 - CGFloat(row) * 24
            guard y > 16 else { break }
            let selected = row == 2
            if selected {
                let highlight = Layers.container(CGRect(x: 10, y: y - 9, width: sidebarWidth - 20, height: 20))
                highlight.cornerRadius = 6
                highlight.backgroundColor = (dark ? RGBA(0xFFFFFF, alpha: 0.08) : RGBA(0x000000, alpha: 0.07)).cgColor
                sidebar.addSublayer(highlight)
            }
            sidebar.addSublayer(pill(CGRect(x: 22, y: y - 4, width: 9, height: 9), color: muted))
            sidebar.addSublayer(pill(CGRect(x: 40, y: y - 3, width: CGFloat(random.next(50...110)), height: 7), color: muted))
        }

        let content = CGRect(x: sidebarWidth + 28, y: 20, width: frame.width - sidebarWidth - 52, height: frame.height - 66)
        switch kind {
        case .editor: code(in: window, area: content, random: &random)
        case .notes: notes(in: window, area: content, random: &random)
        }
        return window
    }

    private static func code(in window: CALayer, area: CGRect, random: inout SeededRandom) {
        let palette: [RGBA] = [RGBA(0xFF7AB2), RGBA(0x6BDFFF), RGBA(0xFC6A5D), RGBA(0xD0BF69), RGBA(0xB281EB), RGBA(0xDFDFE0, alpha: 0.85), RGBA(0xDFDFE0, alpha: 0.85)]
        var indent = 0
        var y = area.maxY
        var line = 0
        while y > area.minY + 8 {
            window.addSublayer(pill(CGRect(x: area.minX - 2, y: y - 3, width: 12, height: 6), color: RGBA(0xFFFFFF, alpha: 0.12)))
            if random.next() > 0.14 {
                if random.next() < 0.12 {
                    window.addSublayer(pill(CGRect(x: area.minX + 26 + CGFloat(indent) * 22, y: y - 3, width: CGFloat(random.next(140...300)), height: 6), color: RGBA(0x7F8C98, alpha: 0.75)))
                } else {
                    var x = area.minX + 26 + CGFloat(indent) * 22
                    for _ in 0..<Int(random.next(2...6)) {
                        let width = CGFloat(random.next(18...86))
                        guard x + width < area.maxX else { break }
                        window.addSublayer(pill(CGRect(x: x, y: y - 3, width: width, height: 6), color: palette[Int(random.next() * Double(palette.count)) % palette.count]))
                        x += width + 7
                    }
                }
                indent = max(0, min(3, indent + (random.next() < 0.3 ? 1 : random.next() < 0.3 ? -1 : 0)))
            }
            y -= 17
            line += 1
        }
    }

    private static func notes(in window: CALayer, area: CGRect, random: inout SeededRandom) {
        window.addSublayer(pill(CGRect(x: area.minX, y: area.maxY - 14, width: area.width * 0.46, height: 14), color: RGBA(0x1D1D1F, alpha: 0.82)))
        var y = area.maxY - 46
        while y > area.minY + 6 {
            let paragraph = Int(random.next(2...4))
            for index in 0..<paragraph {
                guard y > area.minY + 6 else { break }
                let width = index == paragraph - 1 ? area.width * CGFloat(random.next(0.35...0.7)) : area.width * CGFloat(random.next(0.88...1))
                window.addSublayer(pill(CGRect(x: area.minX, y: y, width: width, height: 7), color: RGBA(0x3C3C43, alpha: 0.32)))
                y -= 16
            }
            y -= 14
        }
    }

    private static func pill(_ frame: CGRect, color: RGBA) -> CALayer {
        let layer = Layers.container(frame)
        layer.backgroundColor = color.cgColor
        layer.cornerRadius = frame.height / 2
        return layer
    }
}
