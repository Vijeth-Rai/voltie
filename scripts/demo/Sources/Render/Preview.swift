import Foundation

enum Preview {
    static func render(to directory: URL, times: [Double]) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let film = Storyboard.film()
        let renderer = try FrameRenderer(canvas: film.canvas)
        for time in times {
            film.update(time)
            let buffer = renderer.render(frame: Int(time * Double(Stage.fps)), time: time)
            let url = directory.appendingPathComponent(String(format: "frame-%06.2f.png", time))
            try PNG.write(buffer, to: url)
            print(url.path)
        }
    }
}
