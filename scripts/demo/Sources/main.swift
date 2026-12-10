import AppKit

let arguments = Array(CommandLine.arguments.dropFirst())

func value(after flag: String) -> String? {
    guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

func times(after flag: String) -> [Double] {
    guard let index = arguments.firstIndex(of: flag) else { return [] }
    return arguments[(index + 2)...].compactMap(Double.init)
}

let root = URL(fileURLWithPath: value(after: "--root") ?? FileManager.default.currentDirectoryPath)
Assets.root = root

if let directory = value(after: "--preview") {
    try Preview.render(to: URL(fileURLWithPath: directory), times: times(after: "--preview"))
} else if let directory = value(after: "--stills") {
    let movie = URL(fileURLWithPath: value(after: "--movie") ?? root.appendingPathComponent("dist/voltie-demo.mp4").path)
    try await Stills.extract(from: movie, to: URL(fileURLWithPath: directory), times: times(after: "--stills"))
} else {
    let output = URL(fileURLWithPath: value(after: "--out") ?? root.appendingPathComponent("dist/voltie-demo.mp4").path)
    try Production.render(to: output)
}
