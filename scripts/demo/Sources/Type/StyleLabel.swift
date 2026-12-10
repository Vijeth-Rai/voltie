import AppKit

enum StyleLabel {
    static func make(name: String, index: Int, total: Int, color: RGBA) -> [Headline] {
        let timing = Headline.Timing(enter: 0.02, stagger: 0.03, length: 0.5, rise: 14, blur: 8)
        let kicker = Headline(
            [String(format: "STYLE  %02d / %02d", index, total)],
            font: Typeface.system(20, .semibold),
            color: color.opacity(0.66),
            kern: 2.6,
            leading: 22,
            anchor: CGPoint(x: 98, y: 894),
            timing: timing,
            shadow: color.red > 0.5 ? 0.3 : 0
        )
        var nameTiming = timing
        nameTiming.enter = 0.06
        let title = Headline(
            [name],
            font: Typeface.system(68, .semibold),
            color: color,
            kern: -1.8,
            leading: 72,
            anchor: CGPoint(x: 94, y: 924),
            timing: nameTiming,
            shadow: color.red > 0.5 ? 0.35 : 0
        )
        return [kicker, title]
    }
}
