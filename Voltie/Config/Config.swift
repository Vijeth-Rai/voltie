import AppKit
import CoreText

enum Position: String, Codable, CaseIterable, Identifiable {
    case topLeft, top, topRight
    case left, center, right
    case bottomLeft, bottom, bottomRight

    var id: Self { self }

    var title: String {
        switch self {
        case .topLeft: "Top Left"
        case .top: "Top"
        case .topRight: "Top Right"
        case .left: "Left"
        case .center: "Center"
        case .right: "Right"
        case .bottomLeft: "Bottom Left"
        case .bottom: "Bottom"
        case .bottomRight: "Bottom Right"
        }
    }

    var unit: CGPoint {
        switch self {
        case .topLeft: CGPoint(x: -1, y: 1)
        case .top: CGPoint(x: 0, y: 1)
        case .topRight: CGPoint(x: 1, y: 1)
        case .left: CGPoint(x: -1, y: 0)
        case .center: .zero
        case .right: CGPoint(x: 1, y: 0)
        case .bottomLeft: CGPoint(x: -1, y: -1)
        case .bottom: CGPoint(x: 0, y: -1)
        case .bottomRight: CGPoint(x: 1, y: -1)
        }
    }

    func point(in rect: CGRect, inset: CGFloat = 0) -> CGPoint {
        let area = rect.insetBy(dx: min(inset, rect.width / 2), dy: min(inset, rect.height / 2))
        return CGPoint(x: area.midX + unit.x * area.width / 2, y: area.midY + unit.y * area.height / 2)
    }
}

struct StyleConfig: Codable, Hashable {
    var duration: Double
    var speed: Double
    var intensity: Double
    var opacity: Double
    var size: Double
    var position: Position
}

struct EventConfig: Codable, Hashable {
    var enabled: Bool
    var label: String
    var style: String
    var sound: String?
    var theme: UUID?

    static func defaults(for event: PowerEvent) -> EventConfig {
        switch event {
        case .pluggedIn:
            EventConfig(enabled: true, label: "Charging", style: Halo.id, sound: "hum", theme: Theme.mint.id)
        case .unplugged:
            EventConfig(enabled: true, label: "On Battery", style: Bolt.id, sound: "spark", theme: Theme.ocean.id)
        case .lowBattery:
            EventConfig(enabled: true, label: "Low Battery", style: Halo.id, sound: "drift", theme: Theme.ember.id)
        case .chargeLimit:
            EventConfig(enabled: true, label: "Charge Limit", style: Aurora.id, sound: "glass", theme: Theme.mint.id)
        }
    }
}

enum FontWeight: String, Codable, CaseIterable, Identifiable {
    case light, regular, medium, semibold, bold, heavy

    var id: Self { self }
    var title: String { rawValue.capitalized }

    var system: NSFont.Weight {
        switch self {
        case .light: .light
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        }
    }

    var managerWeight: Int {
        switch self {
        case .light: 3
        case .regular: 5
        case .medium: 6
        case .semibold: 8
        case .bold: 9
        case .heavy: 11
        }
    }
}

struct TextConfig: Codable, Hashable {
    var showPercent: Bool
    var showLabel: Bool
    var font: String
    var weight: FontWeight
    var size: Double
    var color: RGBA

    static let systemRounded = ""
    static let system = "System"
    static let systemMono = "System Mono"
    static let systemFonts = [(systemRounded, "System Rounded"), (system, "System"), (systemMono, "System Mono")]

    static let defaults = TextConfig(showPercent: true, showLabel: true, font: systemRounded, weight: .semibold, size: 22, color: RGBA(0xFFFFFF))

    func font(size: CGFloat, weight override: FontWeight? = nil) -> NSFont {
        let resolved = override ?? weight
        switch font {
        case Self.systemRounded:
            return Self.tabular(.systemFont(ofSize: size, weight: resolved.system), design: .rounded)
        case Self.system:
            return .monospacedDigitSystemFont(ofSize: size, weight: resolved.system)
        case Self.systemMono:
            return .monospacedSystemFont(ofSize: size, weight: resolved.system)
        default:
            return NSFontManager.shared.font(withFamily: font, traits: [], weight: resolved.managerWeight, size: size)
                ?? .monospacedDigitSystemFont(ofSize: size, weight: resolved.system)
        }
    }

    private static func tabular(_ base: NSFont, design: NSFontDescriptor.SystemDesign) -> NSFont {
        let descriptor = (base.fontDescriptor.withDesign(design) ?? base.fontDescriptor).addingAttributes([
            .featureSettings: [[
                NSFontDescriptor.FeatureKey.typeIdentifier: kNumberSpacingType,
                NSFontDescriptor.FeatureKey.selectorIdentifier: kMonospacedNumbersSelector,
            ]],
        ])
        return NSFont(descriptor: descriptor, size: base.pointSize) ?? base
    }
}

struct AudioConfig: Codable, Hashable {
    var volume: Double
    var muted: Bool

    static let defaults = AudioConfig(volume: 0.6, muted: false)
}

struct CustomSound: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var file: String
}

struct Thresholds: Codable, Hashable {
    var low: Int
    var limit: Int

    static let defaults = Thresholds(low: 20, limit: 80)
}

enum DisplayMode: String, Codable, CaseIterable, Identifiable {
    case main, all, selected

    var id: Self { self }
    var title: String { rawValue.capitalized }
}

struct DisplayConfig: Codable, Hashable {
    var mode: DisplayMode
    var selected: [String]

    static let defaults = DisplayConfig(mode: .main, selected: [])
}

struct QuietConfig: Codable, Hashable {
    var fullScreen: Bool
    var screenSharing: Bool
    var calls: Bool
    var scheduled: Bool
    var start: Int
    var end: Int

    static let defaults = QuietConfig(fullScreen: false, screenSharing: true, calls: true, scheduled: false, start: 22 * 60, end: 7 * 60)
}

extension QuietConfig {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = QuietConfig.defaults
        fullScreen = container.lenient(.fullScreen) ?? fallback.fullScreen
        screenSharing = container.lenient(.screenSharing) ?? fallback.screenSharing
        calls = container.lenient(.calls) ?? fallback.calls
        scheduled = container.lenient(.scheduled) ?? fallback.scheduled
        start = container.lenient(.start) ?? fallback.start
        end = container.lenient(.end) ?? fallback.end
    }
}

struct Config: Codable, Hashable {
    var events: [PowerEvent: EventConfig]
    var styles: [String: StyleConfig]
    var themes: [Theme]
    var activeTheme: UUID
    var text: TextConfig
    var audio: AudioConfig
    var customSounds: [CustomSound]
    var thresholds: Thresholds
    var displays: DisplayConfig
    var quiet: QuietConfig
    var menuIcon: String

    static let defaultEvents = Dictionary(uniqueKeysWithValues: PowerEvent.allCases.map { ($0, EventConfig.defaults(for: $0)) })
    static let defaultStyles = Dictionary(uniqueKeysWithValues: Styles.all.map { ($0.id, $0.defaults) })

    static let defaults = Config(
        events: defaultEvents,
        styles: defaultStyles,
        themes: Theme.presets,
        activeTheme: Theme.ocean.id,
        text: .defaults,
        audio: .defaults,
        customSounds: [],
        thresholds: .defaults,
        displays: .defaults,
        quiet: .defaults,
        menuIcon: menuIcons[0]
    )

    static let menuIcons = ["bolt.fill", "bolt.circle", "battery.100.bolt", "powerplug.fill", "bolt.horizontal.fill"]
}

extension Config {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Config.defaults
        events = fallback.events.merging(container.lenient(.events) ?? [:]) { $1 }
        styles = fallback.styles.merging(container.lenient(.styles) ?? [:]) { $1 }
        themes = container.lenient(.themes).flatMap { $0.isEmpty ? nil : $0 } ?? fallback.themes
        activeTheme = container.lenient(.activeTheme) ?? fallback.activeTheme
        text = container.lenient(.text) ?? fallback.text
        audio = container.lenient(.audio) ?? fallback.audio
        customSounds = container.lenient(.customSounds) ?? fallback.customSounds
        thresholds = container.lenient(.thresholds) ?? fallback.thresholds
        displays = container.lenient(.displays) ?? fallback.displays
        quiet = container.lenient(.quiet) ?? fallback.quiet
        menuIcon = container.lenient(.menuIcon) ?? fallback.menuIcon
    }

    subscript(event event: PowerEvent) -> EventConfig {
        get { events[event] ?? .defaults(for: event) }
        set { events[event] = newValue }
    }

    subscript(style id: String) -> StyleConfig {
        get { styles[id] ?? Styles.style(id).defaults }
        set { styles[id] = newValue }
    }

    subscript(theme id: UUID) -> Theme {
        get { themes.first { $0.id == id } ?? theme(nil) }
        set {
            guard let index = themes.firstIndex(where: { $0.id == id }) else { return }
            themes[index] = newValue
        }
    }

    func theme(_ id: UUID?) -> Theme {
        themes.first { $0.id == (id ?? activeTheme) }
            ?? themes.first { $0.id == activeTheme }
            ?? themes.first
            ?? Theme.ocean
    }

    var sharedStyle: String? {
        let ids = Set(PowerEvent.allCases.map { self[event: $0].style })
        return ids.count == 1 ? ids.first : nil
    }

    var sounds: [SoundOption] {
        SoundLibrary.options(custom: customSounds)
    }

    var soundGroups: [SoundGroup] {
        SoundLibrary.groups(custom: customSounds)
    }

    var soundTheme: SoundTheme? {
        SoundTheme.all.first { theme in
            PowerEvent.allCases.allSatisfy { self[event: $0].sound == theme.sounds[$0] }
        }
    }

    mutating func applySoundTheme(_ theme: SoundTheme) {
        for event in PowerEvent.allCases {
            self[event: event].sound = theme.sounds[event]
        }
    }

    func request(for event: PowerEvent, level: Double, style: String? = nil, theme: UUID? = nil) -> OverlayRequest {
        let entry = self[event: event]
        let styleID = style ?? entry.style
        return OverlayRequest(
            event: event,
            label: entry.label,
            level: level,
            style: Styles.style(styleID),
            settings: self[style: styleID],
            theme: self.theme(theme ?? entry.theme),
            text: text
        )
    }

    func previewLevel(for event: PowerEvent, current: Int) -> Double {
        switch event {
        case .lowBattery: Double(thresholds.low) / 100
        case .chargeLimit: Double(thresholds.limit) / 100
        case .pluggedIn, .unplugged: Double(current) / 100
        }
    }

    func soundURL(_ id: String?) -> URL? {
        guard let id else { return nil }
        return sounds.first { $0.id == id }?.url
    }

    mutating func setStyleForAllEvents(_ id: String) {
        for event in PowerEvent.allCases {
            self[event: event].style = id
        }
    }

    mutating func deleteTheme(_ id: UUID) {
        guard themes.count > 1 else { return }
        themes.removeAll { $0.id == id }
        if activeTheme == id, let first = themes.first {
            activeTheme = first.id
        }
        for event in PowerEvent.allCases where self[event: event].theme == id {
            self[event: event].theme = nil
        }
    }

    mutating func restorePresetThemes() {
        for preset in Theme.presets {
            if let index = themes.firstIndex(where: { $0.id == preset.id }) {
                themes[index] = preset
            } else {
                themes.append(preset)
            }
        }
    }

    mutating func deleteSound(_ id: String) {
        customSounds.removeAll { $0.id == id }
        for event in PowerEvent.allCases where self[event: event].sound == id {
            self[event: event].sound = nil
        }
    }

    func sanitized() -> Config {
        var config = self
        if config.themes.isEmpty {
            config.themes = Theme.presets
        }
        if !config.themes.contains(where: { $0.id == config.activeTheme }), let first = config.themes.first {
            config.activeTheme = first.id
        }
        for event in PowerEvent.allCases {
            var entry = config[event: event]
            if let theme = entry.theme, !config.themes.contains(where: { $0.id == theme }) {
                entry.theme = nil
            }
            if !Styles.all.contains(where: { $0.id == entry.style }) {
                entry.style = EventConfig.defaults(for: event).style
            }
            config[event: event] = entry
        }
        config.thresholds.low = min(max(config.thresholds.low, 1), 99)
        config.thresholds.limit = min(max(config.thresholds.limit, 1), 100)
        config.audio.volume = min(max(config.audio.volume, 0), 1)
        return config
    }
}

extension KeyedDecodingContainer {
    func lenient<T: Decodable>(_ key: Key) -> T? {
        (try? decodeIfPresent(T.self, forKey: key)) ?? nil
    }
}
