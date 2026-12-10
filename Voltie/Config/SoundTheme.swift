struct SoundTheme: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let sounds: [PowerEvent: String]

    static let classic = SoundTheme(
        id: "classic",
        name: "Classic",
        detail: "Voltie's original tones",
        sounds: Dictionary(uniqueKeysWithValues: PowerEvent.allCases.compactMap { event in
            EventConfig.defaults(for: event).sound.map { (event, $0) }
        })
    )

    static let all: [SoundTheme] = [
        classic,
        make("crystal", "Crystal", "Airy glass chimes"),
        make("pebble", "Pebble", "Soft wooden taps with a tactile click"),
        make("pulse", "Pulse", "Smooth synth that powers up and down"),
        make("bubble", "Bubble", "Playful water-drop bloops"),
        make("mist", "Mist", "Dreamy ambient swells"),
        make("velvet", "Velvet", "Warm electric piano chords"),
    ]

    static let bundled: [SoundTheme] = all.filter { $0 != classic }

    static func owner(of sound: String) -> (theme: SoundTheme, event: PowerEvent)? {
        for theme in bundled {
            if let event = PowerEvent.allCases.first(where: { theme.sounds[$0] == sound }) {
                return (theme, event)
            }
        }
        return nil
    }

    private static func make(_ id: String, _ name: String, _ detail: String) -> SoundTheme {
        SoundTheme(
            id: id,
            name: name,
            detail: detail,
            sounds: Dictionary(uniqueKeysWithValues: PowerEvent.allCases.map { ($0, "\(id)-\($0.rawValue)") })
        )
    }
}
