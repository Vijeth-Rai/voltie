import AVFoundation

enum Stills {
    static func extract(from movie: URL, to directory: URL, times: [Double]) async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: movie))
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        for time in times {
            let image = try await generator.image(at: CMTime(seconds: time, preferredTimescale: 600)).image
            let url = directory.appendingPathComponent(String(format: "still-%06.2f.png", time))
            try PNG.write(image, to: url)
            print(url.path)
        }
    }
}
