import QuartzCore

final class OverlayClip: Animated {
    let layer = CALayer.sized(Stage.screen)
    let fire: Fire
    let length: Double
    private static let base: CFTimeInterval = 1000

    init(_ fire: Fire, zoom: CGFloat = 1) {
        self.fire = fire
        layer.speed = 0
        layer.timeOffset = Self.base
        let raster = Stage.pointScale * Stage.supersample * max(zoom, 1)
        let rendered = OverlayRenderer.makeRoot(for: fire.request, geometry: Stage.geometry, rasterScale: raster)
        layer.addSublayer(rendered.layer)
        rendered.layer.advance(by: 0)
        length = rendered.timeline.realDuration
    }

    var end: Double {
        fire.at + length
    }

    func update(_ time: Double) {
        let local = time - fire.at
        layer.isHidden = local < 0 || local > length
        layer.timeOffset = Self.base + min(max(local, 0), length)
    }
}
