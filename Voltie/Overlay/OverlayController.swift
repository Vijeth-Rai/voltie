import AppKit

struct OverlayRequest {
    let event: PowerEvent
    let label: String
    let level: Double
    let style: any OverlayStyle
    let settings: StyleConfig
    let theme: Theme
    let text: TextConfig
}

@MainActor
final class OverlayController {
    private var panels: [OverlayPanel] = []
    private var teardown: DispatchWorkItem?

    func present(_ request: OverlayRequest, on screens: [NSScreen]) {
        dismiss()
        let timeline = Timeline(settings: request.settings)
        panels = screens.map { screen in
            let panel = OverlayPanel(screen: screen)
            let context = StyleContext(request: request, screen: screen, timeline: timeline)
            panel.show(scale: screen.backingScaleFactor, speed: timeline.speed, opacity: request.settings.opacity) { root in
                request.style.render(in: root, context: context)
            }
            return panel
        }
        let task = DispatchWorkItem { [weak self] in self?.dismiss() }
        teardown = task
        DispatchQueue.main.asyncAfter(deadline: .now() + timeline.realDuration + 0.1, execute: task)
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
        contentView = view
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(scale: CGFloat, speed: Double, opacity: Double, build: (CALayer) -> Void) {
        guard let host = contentView?.layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let root = CALayer()
        root.frame = host.bounds
        root.speed = Float(speed)
        root.opacity = Float(opacity)
        build(root)
        root.applyContentsScale(scale)
        host.addSublayer(root)
        CATransaction.commit()
        orderFrontRegardless()
    }
}
