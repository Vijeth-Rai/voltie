import AppKit

struct Timeline {
    let intro: Double
    let hold: Double
    let outro: Double
    let speed: Double

    init(settings: StyleConfig, intro: Double = 0.55, outro: Double = 0.45) {
        speed = max(settings.speed, 0.05)
        self.intro = intro
        self.outro = outro
        hold = max(settings.duration, 0) * speed
    }

    var total: Double { intro + hold + outro }
    var holdEnd: Double { intro + hold }
    var realDuration: Double { total / speed }

    var fade: CAKeyframeAnimation {
        keyframes("opacity", [(0, 0.0), (intro * 0.6, 1.0), (holdEnd, 1.0), (total, 0.0)])
    }

    func keyframes(_ keyPath: String, _ frames: [(Double, Any)], easing: CAMediaTimingFunction = .smooth) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: keyPath)
        animation.values = frames.map { $0.1 }
        animation.keyTimes = frames.map { NSNumber(value: min(max($0.0 / total, 0), 1)) }
        animation.timingFunctions = Array(repeating: easing, count: max(frames.count - 1, 1))
        animation.duration = total
        animation.fillMode = .both
        animation.isRemovedOnCompletion = false
        return animation
    }
}

struct StyleContext {
    let event: PowerEvent
    let label: String
    let level: Double
    let theme: Theme
    let text: TextConfig
    let settings: StyleConfig
    let timeline: Timeline
    let bounds: CGRect
    let notch: CGRect?
    let menuBarHeight: CGFloat

    init(request: OverlayRequest, screen: NSScreen, timeline: Timeline) {
        event = request.event
        label = request.label
        level = min(max(request.level, 0), 1)
        theme = request.theme
        text = request.text
        settings = request.settings
        self.timeline = timeline
        bounds = CGRect(origin: .zero, size: screen.frame.size)
        notch = screen.notchRect
        menuBarHeight = screen.menuBarHeight
    }

    var scale: CGFloat { CGFloat(settings.size) }
    var intensity: Double { min(max(settings.intensity, 0), 1) }
    var percent: String { "\(Int((level * 100).rounded()))%" }
}

extension CAMediaTimingFunction {
    static let smooth = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
    static let snappy = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.25, 1)
    static let settle = CAMediaTimingFunction(controlPoints: 0.25, 0.6, 0.3, 1)
    static let linear = CAMediaTimingFunction(name: .linear)
}
