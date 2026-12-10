import Foundation

struct Soundtrack {
    let cues: [Cue]
    let duration: Double
    var pad: Pad?

    func mix() throws -> StereoBuffer {
        var buffer = StereoBuffer(duration: duration)
        pad?.render(into: &buffer)
        var cache: [String: [Float]] = [:]
        for cue in cues {
            if cache[cue.sound] == nil {
                cache[cue.sound] = try StereoBuffer.load(Assets.sound(cue.sound))
            }
            buffer.add(cache[cue.sound]!, at: cue.time, gain: cue.gain, pan: cue.pan)
        }
        buffer.normalize(peak: 0.89)
        return buffer
    }
}
