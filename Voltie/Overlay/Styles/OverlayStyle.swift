import AppKit

protocol OverlayStyle: Sendable {
    static var id: String { get }
    var name: String { get }
    var symbol: String { get }
    var positions: [Position] { get }
    var defaults: StyleConfig { get }
    func render(in root: CALayer, context: StyleContext)
    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect?
}

extension OverlayStyle {
    var id: String { Self.id }

    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect? {
        nil
    }
}

enum Styles {
    static let all: [any OverlayStyle] = [
        NotchPop(), Card(), Numeral(), Orbit(), Cells(),
        Bolt(), Halo(), Aurora(), PortRipple(), Sweep(),
    ]

    static func style(_ id: String) -> any OverlayStyle {
        all.first { $0.id == id } ?? all[0]
    }
}
