import QuartzCore

final class Film {
    let canvas: CALayer
    let duration: Double
    var pad: Pad?
    private let placed: [(start: Double, fade: Double, floor: Double, shot: Shot)]

    init(_ shots: [Shot], opening: (brightness: Double, over: Double), overlap: Double) {
        var start = 0.0
        placed = shots.enumerated().map { index, shot in
            defer { start += shot.duration - overlap }
            return index == 0 ? (start, opening.over, opening.brightness, shot) : (start, overlap, 0, shot)
        }
        duration = placed.last.map { $0.start + $0.shot.duration } ?? 0
        canvas = CALayer.sized(Stage.pixelSize)
        canvas.backgroundColor = CGColor(gray: 0, alpha: 1)
        let viewport = CALayer.sized()
        viewport.setAffineTransform(CGAffineTransform(scaleX: Stage.supersample, y: Stage.supersample))
        canvas.addSublayer(viewport)
        placed.forEach { viewport.addSublayer($0.shot.layer) }
    }

    var frameCount: Int {
        Int((duration * Double(Stage.fps)).rounded())
    }

    var cues: [Cue] {
        placed.flatMap { entry in
            entry.shot.cues.map { Cue(time: entry.start + $0.time, sound: $0.sound, gain: $0.gain, pan: $0.pan) }
        }
    }

    func start(of shot: Shot) -> Double {
        placed.first { $0.shot === shot }?.start ?? 0
    }

    var soundtrack: Soundtrack {
        Soundtrack(cues: cues, duration: duration, pad: pad)
    }

    func update(_ time: Double) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for entry in placed {
            let local = time - entry.start
            let active = local >= 0 && local < entry.shot.duration
            entry.shot.layer.isHidden = !active
            if active {
                entry.shot.layer.opacity = Float(lerp(entry.floor, 1, Curve.drift(progress(local, from: 0, over: entry.fade))))
                entry.shot.update(local)
            }
        }
        CATransaction.commit()
        CATransaction.flush()
    }
}
