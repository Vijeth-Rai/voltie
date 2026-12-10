import Foundation

enum Production {
    static func render(to output: URL) throws {
        let film = Storyboard.film()
        let renderer = try FrameRenderer(canvas: film.canvas)
        let audio = try film.soundtrack.mix()
        let writer = try MovieWriter(url: output, audio: audio)
        let started = Date()
        for frame in 0..<film.frameCount {
            let time = Double(frame) / Double(Stage.fps)
            film.update(time)
            writer.append(renderer.render(frame: frame, time: time), frame: frame)
            if frame % 60 == 0 {
                print(String(format: "%5.1fs / %.1fs", time, film.duration))
            }
        }
        try writer.finish()
        print(String(format: "wrote %@ in %.0fs", output.path, Date().timeIntervalSince(started)))
    }
}
