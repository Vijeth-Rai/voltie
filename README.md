# Voltie

A native macOS menu bar app that plays a short charging animation when your Mac's power state changes. Swift and AppKit, Core Animation overlays, a SwiftUI settings window. No Dock icon.

## Install

1. Download **Voltie.dmg** from the [latest release](https://github.com/Vijeth-Rai/voltie/releases/latest).
2. Open it and drag **Voltie** into **Applications**.
3. Open Voltie. macOS blocks it the first time because it isn't notarized yet: go to **System Settings → Privacy & Security** and click **Open Anyway**.
4. Look for the bolt icon in the menu bar. Use **Preview** to see the animations and **Settings…** to customize them. Voltie turns on **Launch at Login** the first time it runs from Applications, so it starts with your Mac. You can turn that off under **General**.

Requires macOS 13 or later, on Apple silicon or Intel.

## Features

- **10 animation styles**
  - **Notch Pop**: a pill springs out of the notch with a battery glyph, label and a counting percentage.
  - **Card**: a notification-style card slides in from a corner with a progress ring, title and status line.
  - **Numeral**: large, light typography counts up over a soft vignette with a thin progress line.
  - **Orbit**: comet-tailed particles swirl into a gradient ring that fills to the battery level.
  - **Cells**: a large battery lights up segment by segment, then a sheen passes over it.
  - **Bolt**: a lightning bolt traces itself in light, fills to the battery level and sends out a soft shockwave.
  - **Halo**: a glowing frame traces the screen edge to the battery level and breathes.
  - **Aurora**: slow-moving colored light along the top or bottom edge with a floating badge.
  - **Port Ripple**: rings ripple out from a screen edge or corner. They travel inward when you unplug.
  - **Sweep**: a thin gradient bar along the top or bottom edge fills to the battery level.
- **Per-style tuning**: duration, speed, intensity, opacity, size and position.
- **10 themes**: Ocean, Ember, Mint, Graphite, Volt, Dusk, Rose, Glacier, Solar, Neon. The theme editor lets you create, duplicate and delete themes, and edit the gradient stops, background, glow color, radius and strength.
- **7 sound themes**: Classic, Crystal, Pebble, Pulse, Bubble, Mist and Velvet. Picking a theme sets the plug in, unplug, low battery and charge limit sounds in one go, from Settings → Sounds or the menu bar. You can still choose any sound for any event, including 10 standalone tones (bloom, crest, dew, drift, glass, halt, hum, lumen, pulse, spark) or your own imported audio files. Volume control and mute.
- **4 events**, each with its own enabled toggle, label, style, theme (or the global theme) and sound:

  | Event | Fires when | Default style | Default sound | Default theme |
  | --- | --- | --- | --- | --- |
  | Plugged In | power source switches to AC | Halo | hum | Mint |
  | Unplugged | power source switches to battery | Bolt | spark | Ocean |
  | Low Battery | on battery, level drops to the low threshold (default 20%) | Halo | drift | Ember |
  | Charge Limit | on AC, level reaches the limit threshold (default 80%) | Aurora | glass | Mint |

  Charge Limit is only a notification. Voltie does not stop charging. Low Battery and Charge Limit need an internal battery.
- **Text**: show or hide the percentage and label, and set the font family, weight, size and color.
- **Displays**: show overlays on the main display, on all displays, or on the ones you select.
- **Quiet mode**: skip animations and sounds while you share or record your screen, while you're on a call (any app using the microphone or camera), while a full-screen app is in front, or during a daily schedule. Sharing and call detection are on by default.
- **Launch at login** through `SMAppService`, switched on automatically the first time the app runs from Applications.
- **Live preview stage** in Settings: a miniature desktop on the Events, Animations, Themes and Text panes loops the real animation and re-renders instantly as you edit any slider, color or font. Zoom in on the animation or view the whole screen, switch which event is shown, or hit **Play on Screen** for a full-size run. Low Battery and Charge Limit previews use your thresholds; the others use the current battery level. Previews always play, even in quiet mode.
- **Menu bar menu** to preview events, switch the animation for all events, switch the theme, switch the sound theme, mute sounds, and pick one of 5 menu bar icons.
- **JSON import/export** of all settings.

### Settings file

Settings are stored at `~/Library/Application Support/Voltie/settings.json` as pretty-printed JSON with sorted keys, so you can edit them by hand. Imported sounds are copied into `~/Library/Application Support/Voltie/Sounds/`.

Excerpt:

```json
{
  "activeTheme" : "0CEA0000-0000-4000-8000-000000000001",
  "events" : {
    "lowBattery" : {
      "enabled" : true,
      "label" : "Low Battery",
      "sound" : "pulse",
      "style" : "halo",
      "theme" : "0CEA0000-0000-4000-8000-000000000002"
    }
  },
  "thresholds" : {
    "limit" : 80,
    "low" : 20
  },
  "themes" : [
    {
      "background" : "#07121FEB",
      "glow" : "#1FA8FFFF",
      "glowRadius" : 18,
      "glowStrength" : 0.8,
      "gradient" : ["#0066FFFF", "#00C2FFFF", "#7CF3FFFF"],
      "id" : "0CEA0000-0000-4000-8000-000000000001",
      "name" : "Ocean"
    }
  ]
}
```

- Colors are hex strings, either `#RRGGBB` or `#RRGGBBAA`.
- If a key is missing or invalid, Voltie uses the default. Out-of-range thresholds and volume are clamped. An unknown style id resets to that event's default, and an unknown theme id falls back to the global theme.
- `quiet.start` and `quiet.end` are minutes after midnight.
- Voltie reads the file at launch and rewrites it after every change. Quit Voltie before you edit it by hand, or use **Settings > General > Import**.

## Why it's lightweight

- Power changes arrive as IOKit notifications (`IOPSNotificationCreateRunLoopSource`). There's no polling and no timers, so the app does nothing until macOS reports a change.
- Overlay panels are created only when an event fires and are closed as soon as the animation ends.
- Each animation is built once as a Core Animation layer tree, and the system compositor runs it. No app code runs per frame.
- Closing the Settings window releases it and its SwiftUI view hierarchy.
- Settings writes are debounced, and quiet mode is checked only when an event fires.

## Requirements

- macOS 13 Ventura or later, on Apple silicon or Intel
- Xcode 16 or later to build (the project uses synchronized folders)
- Python 3, only if you regenerate the sounds (plus NumPy for the sound themes)

## Build

```sh
xcodebuild -project Voltie.xcodeproj -scheme Voltie -configuration Release -derivedDataPath build/DerivedData build
```

The app is at `build/DerivedData/Build/Products/Release/Voltie.app`. The Release build is a universal binary (arm64 + x86_64) with an ad-hoc signature. Copy it to `/Applications` and open it. Voltie runs in the menu bar. Opening the app again while it's running brings up Settings.

### Testing with launch previews

Launch arguments can trigger a preview right at startup:

```sh
open build/DerivedData/Build/Products/Release/Voltie.app --args -previewEvent pluggedIn -previewStyle orbit
```

- `-previewEvent`: `pluggedIn`, `unplugged`, `lowBattery`, `chargeLimit` (required)
- `-previewStyle`: `notchPop`, `card`, `numeral`, `orbit`, `cells`, `bolt`, `halo`, `aurora`, `portRipple`, `sweep` (optional; defaults to the event's configured style)

`open` ignores `--args` if Voltie is already running, so quit it first.

## Regenerating assets

```sh
python3 scripts/make_sounds.py         # writes the standalone tones to Voltie/Resources/Sounds/*.wav
python3 -m venv .venv && .venv/bin/pip install numpy
.venv/bin/python scripts/make_sound_themes.py   # writes Voltie/Resources/Sounds/<theme>-<event>.m4a
swift scripts/make_icon.swift          # run from the repo root; writes the AppIcon.appiconset PNGs and Contents.json
```

`make_sounds.py` and `make_icon.swift` take an optional output directory as their first argument. `make_sounds.py` uses only the Python standard library. `make_sound_themes.py` needs NumPy and macOS's `afconvert`, and matches the themes' loudness to the standalone tones.

**Adding a built-in sound:** add a generator function to `make_sounds.py` and register it in the dict in `main()`, or drop any `.wav` or `.m4a` into `Voltie/Resources/Sounds/`. Every bundled file becomes a sound, and its id is the file name without the extension. Ids are saved in user settings, so don't rename them later.

**Adding a sound theme:** write four functions named `<theme>_pluggedIn`, `<theme>_unplugged`, `<theme>_lowBattery` and `<theme>_chargeLimit` in `make_sound_themes.py`, add the theme id to `THEMES`, regenerate, then add the theme to `SoundTheme.all` in `Voltie/Config/SoundTheme.swift`.

## Adding an animation style

A style is a value type that conforms to `OverlayStyle` (`Voltie/Overlay/Styles/OverlayStyle.swift`):

```swift
protocol OverlayStyle: Sendable {
    static var id: String { get }
    var name: String { get }
    var symbol: String { get }
    var positions: [Position] { get }
    var defaults: StyleConfig { get }
    func render(in root: CALayer, context: StyleContext)
    func focus(_ settings: StyleConfig, in geometry: ScreenGeometry) -> CGRect?
}
```

`focus` is optional. Return the screen area your animation occupies and the Settings preview zooms in on it.

1. Create `Voltie/Overlay/Styles/Beacon.swift`. The project uses synchronized folders, so Xcode picks the file up without any project edits.

   ```swift
   import AppKit

   struct Beacon: OverlayStyle {
       static let id = "beacon"
       let name = "Beacon"
       let symbol = "circle.circle"
       let positions: [Position] = [.center, .top, .bottom]
       let defaults = StyleConfig(duration: 2, speed: 1, intensity: 0.7, opacity: 1, size: 1, position: .center)

       func render(in root: CALayer, context: StyleContext) {
           let timeline = context.timeline
           let group = Layers.container(context.bounds).added(to: root)
           group.run(timeline.fade)

           let ring = Layers.shape(Shapes.ring(center: .zero, radius: 90 * context.scale), stroke: context.theme.color(at: 0.5), lineWidth: 4 * context.scale)
           ring.glow(context.theme, intensity: context.intensity)
           group.addSublayer(ring)

           let badge = Layers.badge(context, size: context.textSize, window: timeline.intro...(timeline.intro + 0.6))
           badge.layer.position = context.settings.position.point(in: context.bounds, inset: 120 * context.scale + context.menuBarHeight)
           ring.position = badge.layer.position
           group.addSublayer(badge.layer)

           ring.run(timeline.keyframes("transform.scale", [(0, 0.2), (timeline.holdEnd, 1.4), (timeline.total, 1.6)], easing: .settle))
           Motion.reveal(badge.layer, timeline, at: timeline.intro * 0.4)
       }
   }
   ```

2. Register it in `Styles.all`:

   ```swift
   static let all: [any OverlayStyle] = [
       NotchPop(), Card(), Numeral(), Orbit(), Cells(),
       Bolt(), Halo(), Aurora(), PortRipple(), Sweep(), Beacon(),
   ]
   ```

That's all you need. The style shows up in the menu bar, in the Animations pane and in every event's picker. Its `defaults` are merged into existing settings files. To test it, run `--args -previewEvent pluggedIn -previewStyle beacon`.

How rendering works:

- `render` runs once per display, inside a transaction with implicit actions turned off. Build the whole layer tree and attach every `CAAnimation` up front. Don't use timers or completion callbacks.
- Time everything with `context.timeline`, using `intro`, `holdEnd` and `total`. Build animations with `timeline.keyframes(keyPath, [(time, value)], easing:)` or use the ready-made `timeline.fade`. The root layer's `speed` and `opacity` already apply the Speed and Opacity sliders. The panel is destroyed when the timeline ends, so animations that repeat forever are fine.
- Multiply every size by `context.scale` (the Size slider). The context also gives you `intensity` (0 to 1), `level` (0 to 1), `percentValue`, `textSize`, `label`, `event`, `theme` and `text`. Respect `text.showPercent` and `text.showLabel`. `Layers.badge` already does this.
- When placing content near the top, use `context.notch` and `context.menuBarHeight` to keep clear of the notch and menu bar.
- `positions` lists the positions offered in Settings. If it has only one entry, the picker is hidden.
- `id` is saved in user settings. Don't change it once the style has shipped.
- Helpers in `Voltie/Overlay/LayerKit.swift`:
  - Layers: `Layers.container`, `gradient`, `radial`, `shape`, `dot`, `text`, `counter` (a percentage that counts up), `battery`, `badge`, `stack`, `veil`
  - Motion: `Motion.reveal` (blur, scale and fade in and out), `spring`, `follow` (move along a path), `pulse`
  - Shapes: `Shapes.ring`, `arc`, `bolt`, `check`, `halfFrame`, `polyline`, `truncated`, `point`
  - `CALayer` extensions: `glow(_:intensity:boost:)`, `run(_:)`, `added(to:)`
  - Easing curves (in `StyleContext.swift`): `.smooth`, `.snappy`, `.settle`, `.accelerate`, `.linear`

## Adding a theme

Built-in themes are static presets in `Voltie/Config/Theme.swift`. Add one with a fixed UUID that continues the existing sequence, then add it to `presets`:

```swift
static let lagoon = Theme(
    id: UUID(uuidString: "0CEA0000-0000-4000-8000-00000000000B")!,
    name: "Lagoon",
    gradient: [RGBA(0x00A6A6), RGBA(0x3FD1C9), RGBA(0xB8FFF4)],
    background: RGBA(0x021010, alpha: 0.96),
    glow: RGBA(0x2FD3C6),
    glowRadius: 18,
    glowStrength: 0.7
)

static let presets = [ocean, ember, mint, graphite, volt, dusk, rose, glacier, solar, neon, lagoon]
```

- The UUID has to be fixed. Events and `activeTheme` refer to themes by id, and **Restore Built-in Themes** matches presets by id.
- `gradient` needs at least one stop. The editor allows up to six, and `Theme.color(at:)` interpolates evenly between them.
- New installs get the preset automatically. Users with an existing settings file get it from **Settings > Themes > Restore Built-in Themes**.

You don't need code for a personal theme. Create it in the theme editor, or add it to `themes` in `settings.json`.

## Project layout

```
Voltie/
├── App/              VoltieApp (entry point, accessory policy), AppController, StatusMenu
├── Config/           Config, ConfigStore (settings.json), PowerEvent, Theme, SoundTheme, RGBA
├── Overlay/          OverlayController (panels), StyleContext (Timeline), LayerKit (Layers, Shapes), Displays
│   └── Styles/       OverlayStyle protocol and Styles registry, one file per style
├── Power/            PowerMonitor (IOKit), EventDetector, QuietMode, LaunchAtLogin
├── Sound/            SoundLibrary, SoundPlayer
├── UI/               SwiftUI settings panes and SettingsWindowController
└── Resources/        Assets.xcassets (AppIcon), Sounds/*.wav and *.m4a
scripts/
├── make_sounds.py    synthesizes the standalone tones
├── make_sound_themes.py  synthesizes the sound themes
└── make_icon.swift   renders the app icon
Voltie.xcodeproj
```

## License

MIT. See [LICENSE](LICENSE).
