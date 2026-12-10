import SwiftUI

struct PreviewStage: View {
    let style: String?
    let theme: UUID?
    @Binding var event: PowerEvent
    var pickEvent = true
    @EnvironmentObject private var store: ConfigStore
    @Environment(\.appActions) private var actions
    @State private var batteryLevel = PowerMonitor.current().level
    @AppStorage("previewZoom") private var zoomed = true
    private let geometry = ScreenGeometry.primary

    var body: some View {
        let config = store.config
        let request = config.request(
            for: event,
            level: config.previewLevel(for: event, current: batteryLevel),
            style: style,
            theme: theme
        )
        VStack(spacing: 10) {
            StageRepresentable(request: request, geometry: geometry, zoomed: zoomed)
                .aspectRatio(geometry.size.width / geometry.size.height, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: 340)
                .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
            HStack(spacing: 10) {
                if pickEvent {
                    Picker("Event", selection: $event) {
                        ForEach(PowerEvent.allCases) { event in
                            Image(systemName: event.symbol).help(event.title).tag(event)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
                Text(event.title)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Toggle(isOn: $zoomed) {
                    Image(systemName: zoomed ? "minus.magnifyingglass" : "plus.magnifyingglass")
                }
                .toggleStyle(.button)
                .help(zoomed ? "Show the whole screen" : "Zoom in on the animation")
                Button {
                    actions.preview(event, style: style, theme: theme)
                } label: {
                    Label("Play on Screen", systemImage: "play.rectangle")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }
}

private struct StageRepresentable: NSViewRepresentable {
    let request: OverlayRequest
    let geometry: ScreenGeometry
    let zoomed: Bool

    func makeNSView(context: Context) -> StageView {
        StageView(geometry: geometry)
    }

    func updateNSView(_ view: StageView, context: Context) {
        view.show(request)
        view.zoomed = zoomed
    }
}

final class StageView: NSView {
    private let geometry: ScreenGeometry
    private let screen = CALayer()
    private let desktop = CALayer()
    private var current: CALayer?
    private var request: OverlayRequest?
    private var pending: DispatchWorkItem?
    private var cameraScale: CGFloat = 1

    var zoomed = true {
        didSet {
            if zoomed != oldValue { updateCamera(animated: true) }
        }
    }

    init(geometry: ScreenGeometry) {
        self.geometry = geometry
        super.init(frame: .zero)
        wantsLayer = true
        layerUsesCoreImageFilters = true
        layer?.cornerRadius = 12
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
        layer?.backgroundColor = NSColor.black.cgColor
        screen.bounds = CGRect(origin: .zero, size: geometry.size)
        screen.masksToBounds = true
        layer?.addSublayer(screen)
        Desktop.build(in: desktop, geometry: geometry)
        screen.addSublayer(desktop)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    override func layout() {
        super.layout()
        updateCamera(animated: false)
    }

    private var camera: CGRect {
        let full = CGRect(origin: .zero, size: geometry.size)
        guard zoomed, bounds.width > 0, bounds.height > 0, let request,
              let focus = request.style.focus(request.settings, in: geometry)
        else { return full }
        let aspect = bounds.width / bounds.height
        var rect = focus
        if rect.width / rect.height < aspect {
            rect.size.width = rect.height * aspect
        } else {
            rect.size.height = rect.width / aspect
        }
        guard rect.width < full.width, rect.height < full.height else { return full }
        rect.origin.x = min(max(focus.midX - rect.width / 2, 0), full.width - rect.width)
        rect.origin.y = min(max(focus.midY - rect.height / 2, 0), full.height - rect.height)
        return rect
    }

    private func updateCamera(animated: Bool) {
        guard bounds.width > 0 else { return }
        let rect = camera
        let scale = bounds.width / rect.width
        let rasterChanged = abs(scale - cameraScale) > 0.01
        cameraScale = scale
        CATransaction.begin()
        if animated {
            CATransaction.setAnimationDuration(0.45)
            CATransaction.setAnimationTimingFunction(.smooth)
        } else {
            CATransaction.setDisableActions(true)
        }
        screen.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        screen.position = CGPoint(
            x: bounds.midX - scale * (rect.midX - geometry.size.width / 2),
            y: bounds.midY - scale * (rect.midY - geometry.size.height / 2)
        )
        CATransaction.commit()
        if rasterChanged {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            desktop.applyContentsScale(rasterScale)
            current?.applyContentsScale(rasterScale)
            CATransaction.commit()
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            stop()
        } else if request != nil {
            play(from: 0)
        }
    }

    func show(_ next: OverlayRequest) {
        guard next != request else { return }
        let first = request == nil
        request = next
        updateCamera(animated: !first)
        pending?.cancel()
        let task = DispatchWorkItem { [weak self] in
            self?.play(from: first ? 0 : Timeline(settings: next.settings).intro + 0.15)
        }
        pending = task
        DispatchQueue.main.asyncAfter(deadline: .now() + (first ? 0.05 : 0.12), execute: task)
    }

    private var rasterScale: CGFloat {
        (window?.backingScaleFactor ?? 2) * max(cameraScale, 0.2)
    }

    private func play(from offset: Double) {
        guard let request, window != nil else { return }
        pending?.cancel()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        current?.removeFromSuperlayer()
        let rendered = OverlayRenderer.makeRoot(for: request, geometry: geometry, rasterScale: rasterScale)
        screen.addSublayer(rendered.layer)
        rendered.layer.advance(by: offset)
        current = rendered.layer
        CATransaction.commit()

        let remaining = rendered.timeline.realDuration - offset / rendered.timeline.speed
        let task = DispatchWorkItem { [weak self] in self?.play(from: 0) }
        pending = task
        DispatchQueue.main.asyncAfter(deadline: .now() + max(remaining, 0) + 0.9, execute: task)
    }

    private func stop() {
        pending?.cancel()
        pending = nil
        current?.removeFromSuperlayer()
        current = nil
    }
}

private enum Desktop {
    static func build(in layer: CALayer, geometry: ScreenGeometry) {
        let size = geometry.size
        layer.frame = CGRect(origin: .zero, size: size)

        let wallpaper = CAGradientLayer()
        wallpaper.frame = layer.bounds
        wallpaper.colors = [RGBA(0x101A33).cgColor, RGBA(0x26285A).cgColor, RGBA(0x4A2F66).cgColor]
        wallpaper.startPoint = CGPoint(x: 0, y: 1)
        wallpaper.endPoint = CGPoint(x: 1, y: 0)
        layer.addSublayer(wallpaper)

        let sheen = Layers.radial(RGBA(0x8FA8FF), radius: size.width * 0.45, strength: 0.18)
        sheen.position = CGPoint(x: size.width * 0.78, y: size.height * 0.72)
        layer.addSublayer(sheen)

        window(in: layer, frame: CGRect(x: size.width * 0.07, y: size.height * 0.26, width: size.width * 0.44, height: size.height * 0.5), alpha: 0.07)
        window(in: layer, frame: CGRect(x: size.width * 0.4, y: size.height * 0.14, width: size.width * 0.5, height: size.height * 0.46), alpha: 0.1)

        let menuHeight = max(geometry.menuBarHeight, 24)
        let menuBar = Layers.container(CGRect(x: 0, y: size.height - menuHeight, width: size.width, height: menuHeight))
        menuBar.backgroundColor = RGBA(0x000000, alpha: 0.32).cgColor
        layer.addSublayer(menuBar)
        var x: CGFloat = 22
        for width in [18.0, 52, 38, 44, 58, 40] as [CGFloat] {
            let item = pill(CGRect(x: x, y: menuHeight * 0.33, width: width, height: menuHeight * 0.34), alpha: x == 22 ? 0.75 : 0.42)
            menuBar.addSublayer(item)
            x += width + 18
        }
        x = size.width - 22
        for width in [64.0, 22, 22, 22, 26] as [CGFloat] {
            x -= width
            menuBar.addSublayer(pill(CGRect(x: x, y: menuHeight * 0.33, width: width, height: menuHeight * 0.34), alpha: 0.42))
            x -= 16
        }

        if let notch = geometry.notch {
            let cutout = CALayer()
            cutout.frame = notch
            cutout.backgroundColor = RGBA(0x000000).cgColor
            cutout.cornerRadius = 10
            cutout.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
            layer.addSublayer(cutout)
        }

        let dockWidth = min(size.width * 0.46, 640)
        let dock = Layers.container(CGRect(x: (size.width - dockWidth) / 2, y: 8, width: dockWidth, height: 66))
        dock.backgroundColor = RGBA(0xFFFFFF, alpha: 0.12).cgColor
        dock.borderColor = RGBA(0xFFFFFF, alpha: 0.18).cgColor
        dock.borderWidth = 1
        dock.cornerRadius = 20
        layer.addSublayer(dock)
        let tiles = 9
        let tile: CGFloat = 48
        let gap = (dockWidth - tile * CGFloat(tiles)) / CGFloat(tiles + 1)
        let tints: [UInt32] = [0x5AA9FF, 0xFFB84D, 0x7BE495, 0xFF6B6B, 0xB18CFF, 0x4DD8E8, 0xFFD166, 0x9AA5B1, 0xF78FB3]
        for index in 0..<tiles {
            let icon = Layers.container(CGRect(x: gap + CGFloat(index) * (tile + gap), y: 9, width: tile, height: tile))
            icon.backgroundColor = RGBA(tints[index], alpha: 0.55).cgColor
            icon.cornerRadius = 12
            dock.addSublayer(icon)
        }
    }

    private static func window(in layer: CALayer, frame: CGRect, alpha: Double) {
        let window = Layers.container(frame)
        window.backgroundColor = RGBA(0xFFFFFF, alpha: alpha).cgColor
        window.borderColor = RGBA(0xFFFFFF, alpha: 0.1).cgColor
        window.borderWidth = 1
        window.cornerRadius = 14
        window.shadowColor = RGBA(0x000000).cgColor
        window.shadowOpacity = 0.35
        window.shadowRadius = 24
        window.shadowOffset = CGSize(width: 0, height: -8)
        layer.addSublayer(window)
        let bar = Layers.container(CGRect(x: 0, y: frame.height - 34, width: frame.width, height: 34))
        bar.backgroundColor = RGBA(0xFFFFFF, alpha: 0.05).cgColor
        window.addSublayer(bar)
        for index in 0..<3 {
            let light = Layers.dot(radius: 6, color: RGBA(0xFFFFFF, alpha: 0.22))
            light.position = CGPoint(x: 20 + CGFloat(index) * 20, y: 17)
            bar.addSublayer(light)
        }
        for row in 0..<4 {
            let line = pill(CGRect(x: 24, y: frame.height - 70 - CGFloat(row) * 30, width: frame.width * (row % 2 == 0 ? 0.62 : 0.44), height: 10), alpha: 0.1)
            window.addSublayer(line)
        }
    }

    private static func pill(_ frame: CGRect, alpha: Double) -> CALayer {
        let layer = Layers.container(frame)
        layer.backgroundColor = RGBA(0xFFFFFF, alpha: alpha).cgColor
        layer.cornerRadius = frame.height / 2
        return layer
    }
}
