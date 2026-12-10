import Foundation

struct Pad {
    struct Chord {
        let start: Double
        let notes: [Double]
    }

    let chords: [Chord]
    let level: Double
    let fade: Double

    func render(into buffer: inout StereoBuffer) {
        let rate = StereoBuffer.rate
        let total = Double(buffer.count) / rate
        let crossfade = 1.2
        var smoothLeft = 0.0
        var smoothRight = 0.0
        let cutoff = 1 - exp(-2 * Double.pi * 900 / rate)
        var phases = chords.map { Array(repeating: 0.0, count: $0.notes.count * 2) }
        for index in 0..<buffer.count {
            let time = Double(index) / rate
            let envelope = min(time / fade, 1) * min(max((total - time) / fade, 0), 1)
            var left = 0.0
            var right = 0.0
            for (slot, chord) in chords.enumerated() {
                let end = slot + 1 < chords.count ? chords[slot + 1].start : total + crossfade
                let rise = slot == 0 ? 1 : min(max((time - chord.start) / crossfade, 0), 1)
                let fall = min(max((end + crossfade - time) / crossfade, 0), 1)
                let weight = sin(rise * .pi / 2) * sin(fall * .pi / 2)
                guard weight > 0 else { continue }
                for (voice, frequency) in chord.notes.enumerated() {
                    let shimmer = 0.75 + 0.25 * sin(2 * .pi * (0.07 + 0.013 * Double(voice)) * time + Double(voice))
                    let gain = weight * shimmer / sqrt(Double(voice) + 1)
                    for side in 0..<2 {
                        let detune = side == 0 ? 0.9978 : 1.0022
                        let phaseIndex = voice * 2 + side
                        phases[slot][phaseIndex] += 2 * .pi * frequency * detune / rate
                        let phase = phases[slot][phaseIndex]
                        let sample = (sin(phase) + 0.18 * sin(2 * phase)) * gain
                        if side == 0 { left += sample } else { right += sample }
                    }
                }
            }
            smoothLeft += (left - smoothLeft) * cutoff
            smoothRight += (right - smoothRight) * cutoff
            buffer.left[index] += Float(smoothLeft * level * envelope)
            buffer.right[index] += Float(smoothRight * level * envelope)
        }
    }
}
