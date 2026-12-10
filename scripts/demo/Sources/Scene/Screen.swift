import AppKit

final class Screen {
    struct Window {
        var kind: AppWindow.Kind
        var frame: CGRect
        var seed: UInt64 = 1
    }

    let layer = CALayer.sized(Stage.screen)
    let apps = CALayer.sized(Stage.screen)
    let overlays = CALayer.sized(Stage.screen)
    let marks = CALayer.sized(Stage.screen)
    let menuBar: MenuBar

    init(wallpaper: Wallpaper, windows: [Window] = [], voltie: Bool = true, menus: Bool = true) {
        layer.masksToBounds = true
        let backdrop = CALayer.sized(Stage.screen)
        backdrop.contents = WallpaperLibrary.image(wallpaper)
        backdrop.contentsGravity = .resize
        layer.addSublayer(backdrop)
        layer.addSublayer(apps)
        for window in windows {
            let built = AppWindow.make(window.kind, frame: window.frame, seed: window.seed)
            built.applyContentsScale(Stage.chromeScale)
            apps.addSublayer(built)
        }
        menuBar = MenuBar(voltie: voltie, menus: menus)
        layer.addSublayer(menuBar.layer)
        layer.addSublayer(overlays)
        layer.addSublayer(Self.bezel())
        layer.addSublayer(marks)
    }

    private static func bezel() -> CALayer {
        let bezel = CALayer.sized(Stage.screen)
        let notch = Stage.notch
        let flare: CGFloat = 6
        let radius: CGFloat = 9
        let path = CGMutablePath()
        path.move(to: CGPoint(x: notch.minX - flare, y: notch.maxY))
        path.addQuadCurve(to: CGPoint(x: notch.minX, y: notch.maxY - flare), control: CGPoint(x: notch.minX, y: notch.maxY))
        path.addLine(to: CGPoint(x: notch.minX, y: notch.minY + radius))
        path.addQuadCurve(to: CGPoint(x: notch.minX + radius, y: notch.minY), control: CGPoint(x: notch.minX, y: notch.minY))
        path.addLine(to: CGPoint(x: notch.maxX - radius, y: notch.minY))
        path.addQuadCurve(to: CGPoint(x: notch.maxX, y: notch.minY + radius), control: CGPoint(x: notch.maxX, y: notch.minY))
        path.addLine(to: CGPoint(x: notch.maxX, y: notch.maxY - flare))
        path.addQuadCurve(to: CGPoint(x: notch.maxX + flare, y: notch.maxY), control: CGPoint(x: notch.maxX, y: notch.maxY))
        path.closeSubpath()
        let corner: CGFloat = 11
        let height = Stage.screen.height
        let width = Stage.screen.width
        path.move(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: corner, y: height))
        path.addQuadCurve(to: CGPoint(x: 0, y: height - corner), control: CGPoint(x: 0, y: height))
        path.closeSubpath()
        path.move(to: CGPoint(x: width, y: height))
        path.addLine(to: CGPoint(x: width, y: height - corner))
        path.addQuadCurve(to: CGPoint(x: width - corner, y: height), control: CGPoint(x: width, y: height))
        path.closeSubpath()
        bezel.addSublayer(Layers.shape(path, fill: RGBA(0x000000)))
        return bezel
    }
}

enum WallpaperLibrary {
    private static var painted: [UInt64: CGImage] = [:]

    static func image(_ wallpaper: Wallpaper) -> CGImage {
        if let image = painted[wallpaper.seed] { return image }
        let image = WallpaperPainter.paint(wallpaper, scale: 2)
        painted[wallpaper.seed] = image
        return image
    }
}
