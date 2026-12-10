import Foundation

struct Fire {
    var at: Double
    var event: PowerEvent
    var level: Double
    var gain = 1.0
    var pan = 0.0

    var request: OverlayRequest {
        Config.defaults.request(for: event, level: level)
    }

    var cue: Cue? {
        Config.defaults[event: event].sound.map { Cue(time: at, sound: $0, gain: gain, pan: pan) }
    }
}
