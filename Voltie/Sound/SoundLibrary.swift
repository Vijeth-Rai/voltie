import AppKit

struct SoundOption: Identifiable, Hashable {
    let id: String
    let name: String
    let title: String
    let url: URL
    let isCustom: Bool
}

struct SoundGroup: Identifiable {
    let id: String
    let name: String
    let sounds: [SoundOption]
}

enum SoundLibrary {
    private static let extensions = ["wav", "m4a"]

    static let builtIn: [SoundOption] = extensions
        .flatMap { Bundle.main.urls(forResourcesWithExtension: $0, subdirectory: nil) ?? [] }
        .map(option)
        .sorted { $0.name < $1.name }

    static func options(custom: [CustomSound]) -> [SoundOption] {
        builtIn + imported(custom)
    }

    static func groups(custom: [CustomSound]) -> [SoundGroup] {
        let tones = builtIn.filter { SoundTheme.owner(of: $0.id) == nil }
        let themes = SoundTheme.bundled.map { theme in
            SoundGroup(
                id: theme.id,
                name: theme.name,
                sounds: PowerEvent.allCases.compactMap { event in builtIn.first { $0.id == theme.sounds[event] } }
            )
        }
        let groups = [SoundGroup(id: "tones", name: "Tones", sounds: tones)] + themes
            + [SoundGroup(id: "imported", name: "Imported", sounds: imported(custom))]
        return groups.filter { !$0.sounds.isEmpty }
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

    private static func option(_ url: URL) -> SoundOption {
        let id = url.deletingPathExtension().lastPathComponent
        guard let owner = SoundTheme.owner(of: id) else {
            return SoundOption(id: id, name: id.capitalized, title: id.capitalized, url: url, isCustom: false)
        }
        return SoundOption(id: id, name: "\(owner.theme.name) · \(owner.event.title)", title: owner.event.title, url: url, isCustom: false)
    }

    private static func imported(_ custom: [CustomSound]) -> [SoundOption] {
        custom.map {
            SoundOption(id: $0.id, name: $0.name, title: $0.name, url: Storage.soundsDirectory.appendingPathComponent($0.file), isCustom: true)
        }
    }
}

final class SoundPlayer: NSObject, NSSoundDelegate {
    private var playing: [NSSound] = []
    private var pending: DispatchWorkItem?

    func play(_ url: URL, volume: Double) {
        play([url], volume: volume)
    }

    func play(_ urls: [URL], volume: Double) {
        pending?.cancel()
        playing.forEach { $0.stop() }
        playing.removeAll()
        start(urls[...], volume: volume)
    }

    private func start(_ urls: ArraySlice<URL>, volume: Double) {
        guard let url = urls.first else { return }
        let rest = urls.dropFirst()
        guard let sound = NSSound(contentsOf: url, byReference: true) else {
            start(rest, volume: volume)
            return
        }
        sound.volume = Float(volume)
        sound.delegate = self
        playing.append(sound)
        sound.play()
        guard !rest.isEmpty else { return }
        let task = DispatchWorkItem { [weak self] in self?.start(rest, volume: volume) }
        pending = task
        DispatchQueue.main.asyncAfter(deadline: .now() + min(sound.duration, 1.1) + 0.3, execute: task)
    }

    func sound(_ sound: NSSound, didFinishPlaying flag: Bool) {
        playing.removeAll { $0 === sound }
    }
}
