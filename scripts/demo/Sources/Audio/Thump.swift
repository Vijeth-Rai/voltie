import Foundation

enum Thump {
    static func samples(length: Double = 0.9) -> [Float] {
        let rate = StereoBuffer.rate
        var phase = 0.0
        return (0..<Int(length * rate)).map { index in
            let time = Double(index) / rate
            let frequency = 46 + 70 * exp(-time / 0.045)
            phase += 2 * .pi * frequency / rate
            let attack = min(time / 0.004, 1)
            return Float(sin(phase) * attack * exp(-time / 0.32))
        }
    }
}
