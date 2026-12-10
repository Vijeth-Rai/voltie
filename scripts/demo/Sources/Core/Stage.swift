import AppKit

enum Stage {
    static let frame = CGSize(width: 1920, height: 1080)
    static let supersample: CGFloat = 2
    static let fps = 60
    static let screen = CGSize(width: 1440, height: 810)
    static let menuBarHeight: CGFloat = 32
    static let notch = CGRect(x: 630, y: 778, width: 180, height: 32)
    static let geometry = ScreenGeometry(size: screen, notch: notch, menuBarHeight: menuBarHeight)
    static let pointScale = frame.width / screen.width
    static let chromeScale: CGFloat = 8

    static var pixelSize: CGSize {
        CGSize(width: frame.width * supersample, height: frame.height * supersample)
    }
}
