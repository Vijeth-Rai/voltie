import AppKit

struct SoundOption: Identifiable, Hashable {
    let id: String
    let name: String
    let url: URL
    let isCustom: Bool
}

enum SoundLibrary {
    static let builtIn: [SoundOption] = (Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: nil) ?? [])
        .map { url in
            let id = url.deletingPathExtension().lastPathComponent
            return SoundOption(id: id, name: id.capitalized, url: url, isCustom: false)
        }
        .sorted { $0.name < $1.name }

    static func options(custom: [CustomSound]) -> [SoundOption] {
        builtIn + custom.map {
            SoundOption(id: $0.id, name: $0.name, url: Storage.soundsDirectory.appendingPathComponent($0.file), isCustom: true)
        }
    }

    static func importSound(from source: URL) throws -> CustomSound {
        let id = "custom-" + UUID().uuidString
        let file = id + "." + source.pathExtension.lowercased()
        try FileManager.default.copyItem(at: source, to: Storage.soundsDirectory.appendingPathComponent(file))
        return CustomSound(id: id, name: source.deletingPathExtension().lastPathComponent, file: file)
    }

    static func remove(_ sound: CustomSound) {
        try? FileManager.default.removeItem(at: Storage.soundsDirectory.appendingPathComponent(sound.file))
    }
}

final class SoundPlayer: NSObject, NSSoundDelegate {
    private var current: NSSound?

    func play(_ url: URL, volume: Double) {
        current?.stop()
        guard let sound = NSSound(contentsOf: url, byReference: true) else { return }
        sound.volume = Float(volume)
        sound.delegate = self
        current = sound
        sound.play()
    }

    func sound(_ sound: NSSound, didFinishPlaying flag: Bool) {
        if sound === current {
            current = nil
        }
    }
}
