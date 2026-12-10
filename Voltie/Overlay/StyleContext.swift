import AppKit

struct ScreenGeometry: Equatable {
    var size: CGSize
    var notch: CGRect?
    var menuBarHeight: CGFloat

    init(size: CGSize, notch: CGRect?, menuBarHeight: CGFloat) {
        self.size = size
        self.notch = notch
        self.menuBarHeight = menuBarHeight
    }

    init(screen: NSScreen) {
        self.init(size: screen.frame.size, notch: screen.notchRect, menuBarHeight: screen.menuBarHeight)
    }

    static var primary: ScreenGeometry {
        NSScreen.screens.first.map(ScreenGeometry.init(screen:)) ?? ScreenGeometry(
            size: CGSize(width: 1512, height: 982),
            notch: CGRect(x: 666, y: 950, width: 180, height: 32),
            menuBarHeight: 32
        )
    }
}

struct Timeline {
    let intro: Double
    let hold: Double
    let outro: Double
    let speed: Double

    init(settings: StyleConfig, intro: Double = 0.6, outro: Double = 0.5) {
        speed = max(settings.speed, 0.05)
        self.intro = intro
        self.outro = outro
        hold = max(settings.duration, 0) * speed
    }

    var total: Double { intro + hold + outro }
    var holdEnd: Double { intro + hold }
    var realDuration: Double { total / speed }

    var fade: CAKeyframeAnimation {
        keyframes("opacity", [(0, 0.0), (intro * 0.4, 1.0), (holdEnd, 1.0), (total, 0.0)])
    }

    func keyframes(_ keyPath: String, _ frames: [(Double, Any)], easing: CAMediaTimingFunction = .smooth) -> CAKeyframeAnimation {
        var cursor = 0.0
        let times = frames.map { frame -> NSNumber in
            cursor = min(max(cursor, frame.0), total)
            return NSNumber(value: cursor / total)
        }
        let animation = CAKeyframeAnimation(keyPath: keyPath)
        animation.values = frames.map { $0.1 }
        animation.keyTimes = times
        animation.timingFunctions = Array(repeating: easing, count: max(frames.count - 1, 1))
        animation.duration = total
        animation.fillMode = .both
        animation.isRemovedOnCompletion = false
        return animation
    }

    func group(_ animations: [CAAnimation]) -> CAAnimationGroup {
        let group = CAAnimationGroup()
        group.animations = animations
        group.duration = total
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        return group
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
    let rasterScale: CGFloat

    init(request: OverlayRequest, geometry: ScreenGeometry, timeline: Timeline, rasterScale: CGFloat) {
        event = request.event
        label = request.label
        level = min(max(request.level, 0), 1)
        theme = request.theme
        text = request.text
        settings = request.settings
        self.timeline = timeline
        bounds = CGRect(origin: .zero, size: geometry.size)
        notch = geometry.notch
        menuBarHeight = geometry.menuBarHeight
        self.rasterScale = rasterScale
    }

    var scale: CGFloat { CGFloat(settings.size) }
    var intensity: Double { min(max(settings.intensity, 0), 1) }
    var percentValue: Int { Int((level * 100).rounded()) }
    var showsLabel: Bool { text.showLabel && !label.isEmpty }
    var textSize: CGFloat { CGFloat(text.size) * scale }
}

extension CAMediaTimingFunction {
    static let smooth = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
    static let snappy = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.25, 1)
    static let settle = CAMediaTimingFunction(controlPoints: 0.22, 0.75, 0.25, 1)
    static let accelerate = CAMediaTimingFunction(controlPoints: 0.55, 0, 0.75, 0.3)
    static let linear = CAMediaTimingFunction(name: .linear)
}
