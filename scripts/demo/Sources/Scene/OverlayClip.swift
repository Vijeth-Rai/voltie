import QuartzCore

final class OverlayClip {
    let layer = CALayer.sized(Stage.screen)
    let start: Double
    let length: Double
    private let entry: Double
    private static let base: CFTimeInterval = 1000

    init(_ request: OverlayRequest, at start: Double, entry: Double = 0, zoom: CGFloat) {
        self.start = start
        self.entry = entry
        layer.speed = 0
        layer.timeOffset = Self.base
        let raster = Stage.pointScale * Stage.supersample * max(zoom, 1)
        let rendered = OverlayRenderer.makeRoot(for: request, geometry: Stage.geometry, rasterScale: raster)
        layer.addSublayer(rendered.layer)
        rendered.layer.advance(by: 0)
        length = rendered.timeline.realDuration
    }

    func update(_ time: Double) {
        let local = time - start + entry
        layer.isHidden = local < 0 || local > length
        layer.timeOffset = Self.base + min(max(local, 0), length)
    }
}
