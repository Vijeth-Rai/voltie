import AVFoundation

struct StereoBuffer {
    static let rate = 44100.0

    var left: [Float]
    var right: [Float]

    init(duration: Double) {
        let count = Int((duration * Self.rate).rounded(.up))
        left = Array(repeating: 0, count: count)
        right = Array(repeating: 0, count: count)
    }

    var count: Int { left.count }

    mutating func add(_ samples: [Float], at time: Double, gain: Double, pan: Double) {
        let start = Int((time * Self.rate).rounded())
        let leftGain = Float(gain * min(1, 1 - pan))
        let rightGain = Float(gain * min(1, 1 + pan))
        for (index, sample) in samples.enumerated() {
            let target = start + index
            guard target >= 0, target < count else { continue }
            left[target] += sample * leftGain
            right[target] += sample * rightGain
        }
    }

    mutating func normalize(peak ceiling: Float) {
        let peak = max(left.map(abs).max() ?? 0, right.map(abs).max() ?? 0)
        guard peak > ceiling else { return }
        let gain = ceiling / peak
        for index in 0..<count {
            left[index] *= gain
            right[index] *= gain
        }
    }

    static func load(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        let samples = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
        let ratio = file.processingFormat.sampleRate / rate
        guard abs(ratio - 1) > 0.0001 else { return samples }
        let length = Int(Double(samples.count) / ratio)
        return (0..<length).map { index in
            let position = Double(index) * ratio
            let base = Int(position)
            let next = min(base + 1, samples.count - 1)
            let fraction = Float(position - Double(base))
            return samples[base] * (1 - fraction) + samples[next] * fraction
        }
    }
}
