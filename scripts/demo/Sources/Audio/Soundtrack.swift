import Foundation

struct Soundtrack {
    let cues: [Cue]
    let duration: Double
    var pad: Pad?
    var thumps: [Double] = []

    func mix() throws -> StereoBuffer {
        var buffer = StereoBuffer(duration: duration)
        pad?.render(into: &buffer)
        let thump = Thump.samples()
        for time in thumps {
            buffer.add(thump, at: time, gain: 0.32, pan: 0)
        }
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
