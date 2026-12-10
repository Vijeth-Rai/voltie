import Foundation

struct Fire {
    var at: Double
    var event: PowerEvent
    var style: String
    var theme: Theme
    var level: Double
    var entry = 0.0
    var sound: String?
    var gain = 1.0
    var pan = 0.0
    var position: Position?
    var hold: Double?

    var request: OverlayRequest {
        var config = Config.defaults
        if let position {
            config[style: style].position = position
        }
        if let hold {
            config[style: style].duration = hold
        }
        return config.request(for: event, level: level, style: style, theme: theme.id)
    }

    var cue: Cue? {
        guard let sound = sound ?? EventConfig.defaults(for: event).sound else { return nil }
        return Cue(time: max(at, 0), sound: sound, gain: gain, pan: pan)
    }
}
