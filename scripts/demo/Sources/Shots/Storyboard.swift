import AppKit

enum Storyboard {
    static let white = RGBA(0xFFFFFF)

    static func film() -> Film {
        let opening = hook()
        let beats = events()
        let reel = montage()
        let themes = ThemesShot()
        let closing = EndCard()
        let film = Film([opening] + beats + reel + [themes, closing])
        film.pad = Pad(chords: [
            Pad.Chord(start: 0, notes: [87.31, 130.81, 220.0, 329.63, 392.0]),
            Pad.Chord(start: film.start(of: reel[0]), notes: [73.42, 110.0, 174.61, 261.63, 329.63]),
            Pad.Chord(start: film.start(of: themes), notes: [58.27, 87.31, 146.83, 220.0, 261.63]),
            Pad.Chord(start: film.start(of: closing), notes: [87.31, 130.81, 220.0, 329.63, 392.0]),
        ], level: 0.026, fade: 1.4)
        film.accents = [0, film.start(of: closing) + 0.1]
        return film
    }
}
