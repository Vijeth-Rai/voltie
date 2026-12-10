import AppKit

struct OverlayRequest: Equatable {
    let event: PowerEvent
    let label: String
    let level: Double
    let style: any OverlayStyle
    let settings: StyleConfig
    let theme: Theme
    let text: TextConfig

    static func == (lhs: OverlayRequest, rhs: OverlayRequest) -> Bool {
        lhs.event == rhs.event && lhs.label == rhs.label && lhs.level == rhs.level && lhs.style.id == rhs.style.id
            && lhs.settings == rhs.settings && lhs.theme == rhs.theme && lhs.text == rhs.text
    }
}

enum OverlayRenderer {
    static func makeRoot(for request: OverlayRequest, geometry: ScreenGeometry, rasterScale: CGFloat) -> (layer: CALayer, timeline: Timeline) {
        let timeline = Timeline(settings: request.settings)
        let context = StyleContext(request: request, geometry: geometry, timeline: timeline, rasterScale: rasterScale)
        let root = CALayer()
        root.frame = CGRect(origin: .zero, size: geometry.size)
        root.speed = Float(timeline.speed)
        root.opacity = Float(request.settings.opacity)
        request.style.render(in: root, context: context)
        root.applyContentsScale(rasterScale)
        return (root, timeline)
    }
}

@MainActor
final class OverlayController {
    private var panels: [OverlayPanel] = []
    private var teardown: DispatchWorkItem?

    func present(_ request: OverlayRequest, on screens: [NSScreen]) {
        dismiss()
        var duration = 0.0
        panels = screens.map { screen in
            let panel = OverlayPanel(screen: screen)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            let rendered = OverlayRenderer.makeRoot(for: request, geometry: ScreenGeometry(screen: screen), rasterScale: screen.backingScaleFactor)
            panel.contentView?.layer?.addSublayer(rendered.layer)
            CATransaction.commit()
            panel.orderFrontRegardless()
            duration = max(duration, rendered.timeline.realDuration)
            return panel
        }
        let task = DispatchWorkItem { [weak self] in self?.dismiss() }
        teardown = task
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.1, execute: task)
    }

    func dismiss() {
        teardown?.cancel()
        teardown = nil
        panels.forEach { $0.close() }
        panels.removeAll()
    }
}

final class OverlayPanel: NSPanel {
    init(screen: NSScreen) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        setFrame(screen.frame, display: false)
        let view = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        view.layerUsesCoreImageFilters = true
        contentView = view
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
