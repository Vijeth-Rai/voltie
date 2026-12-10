import Foundation

enum Assets {
    static var root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    static func sound(_ id: String) -> URL {
        let folder = root.appendingPathComponent("Voltie/Resources/Sounds")
        let candidates = ["wav", "m4a"].map { folder.appendingPathComponent(id).appendingPathExtension($0) }
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) } ?? candidates[0]
    }

    static var icon: URL {
        root.appendingPathComponent("Voltie/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png")
    }
}
