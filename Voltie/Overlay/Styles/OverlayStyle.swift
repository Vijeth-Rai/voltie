import QuartzCore

protocol OverlayStyle: Sendable {
    static var id: String { get }
    var name: String { get }
    var symbol: String { get }
    var positions: [Position] { get }
    var defaults: StyleConfig { get }
    func render(in root: CALayer, context: StyleContext)
}

extension OverlayStyle {
    var id: String { Self.id }
}

enum Styles {
    static let all: [any OverlayStyle] = [NotchPop(), PortRipple(), Orbit(), Sweep(), Halo()]

    static func style(_ id: String) -> any OverlayStyle {
        all.first { $0.id == id } ?? all[0]
    }
}
