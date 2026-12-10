import Foundation

@MainActor
final class ConfigStore: ObservableObject {
    @Published var config: Config {
        didSet {
            if config != oldValue { scheduleSave() }
        }
    }

    private var pendingSave: DispatchWorkItem?

    init() {
        config = (try? Self.load(from: Storage.configFile)) ?? .defaults
    }

    func reset() {
        var fresh = Config.defaults
        fresh.customSounds = config.customSounds
        config = fresh
    }

    func importConfig(from url: URL) throws {
        config = try Self.load(from: url)
    }

    func exportConfig(to url: URL) throws {
        try Self.encode(config).write(to: url, options: .atomic)
    }

    func addSound(from url: URL) throws -> CustomSound {
        let sound = try SoundLibrary.importSound(from: url)
        config.customSounds.append(sound)
        return sound
    }

    func removeSound(_ sound: CustomSound) {
        SoundLibrary.remove(sound)
        config.deleteSound(sound.id)
    }

    func flush() {
        guard let pending = pendingSave else { return }
        pending.cancel()
        pendingSave = nil
        try? Self.encode(config).write(to: Storage.configFile, options: .atomic)
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        let snapshot = config
        let task = DispatchWorkItem { [weak self] in
            self?.pendingSave = nil
            try? Self.encode(snapshot).write(to: Storage.configFile, options: .atomic)
        }
        pendingSave = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: task)
    }

    private nonisolated static func load(from url: URL) throws -> Config {
        try JSONDecoder().decode(Config.self, from: Data(contentsOf: url)).sanitized()
    }

    private nonisolated static func encode(_ config: Config) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(config)
    }
}

enum Storage {
    static let directory = folder(
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Voltie", isDirectory: true)
    )

    static let soundsDirectory = folder(directory.appendingPathComponent("Sounds", isDirectory: true))

    static var configFile: URL {
        directory.appendingPathComponent("settings.json")
    }

    private static func folder(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
