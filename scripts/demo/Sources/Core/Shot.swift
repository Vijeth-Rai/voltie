import QuartzCore

struct Cue {
    let time: Double
    let sound: String
    var gain = 1.0
    var pan = 0.0
}

protocol Shot: AnyObject {
    var duration: Double { get }
    var layer: CALayer { get }
    var cues: [Cue] { get }
    func update(_ time: Double)
}

extension CALayer {
    static func sized(_ size: CGSize = Stage.frame) -> CALayer {
        let layer = CALayer()
        layer.anchorPoint = .zero
        layer.bounds = CGRect(origin: .zero, size: size)
        layer.position = .zero
        return layer
    }
}
