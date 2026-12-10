import Foundation

enum Assets {
    static var root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    static func sound(_ id: String) -> URL {
        root.appendingPathComponent("Voltie/Resources/Sounds/\(id).wav")
    }

    static var icon: URL {
        root.appendingPathComponent("Voltie/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png")
    }
}
