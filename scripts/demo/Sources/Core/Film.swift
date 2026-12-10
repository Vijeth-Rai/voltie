import QuartzCore

final class Film {
    let canvas: CALayer
    let duration: Double
    var pad: Pad?
    var accents: [Double] = []
    private let placed: [(start: Double, shot: Shot)]

    init(_ shots: [Shot]) {
        var start = 0.0
        placed = shots.map { shot in
            defer { start += shot.duration }
            return (start, shot)
        }
        duration = start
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
        Soundtrack(cues: cues, duration: duration, pad: pad, thumps: accents)
    }

    func update(_ time: Double) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for entry in placed {
            let local = time - entry.start
            let active = local >= 0 && local < entry.shot.duration
            entry.shot.layer.isHidden = !active
            if active {
                entry.shot.update(local)
            }
        }
        CATransaction.commit()
        CATransaction.flush()
    }
}
