# Voltie for coding agents

Voltie is a native macOS menu bar app (Swift, AppKit, SwiftUI, Core Animation) that plays an animation and a sound when the Mac is plugged in or unplugged, drops to low battery, or reaches its charge limit. It has no dependencies beyond the system frameworks.

## Build and check

```sh
xcodebuild -project Voltie.xcodeproj -scheme Voltie -configuration Release -derivedDataPath build/DerivedData build
open build/DerivedData/Build/Products/Release/Voltie.app --args -previewEvent pluggedIn -previewStyle halo
```

- A change is done when the build succeeds with zero warnings.
- Quit Voltie before relaunching, because `open` ignores `--args` while it's running.
- To check visuals, trigger a preview with launch args and run `screencapture -x out.png` while it plays.
- Event ids are `pluggedIn`, `unplugged`, `lowBattery` and `chargeLimit`.
- Style ids are `notchPop`, `card`, `numeral`, `orbit`, `cells`, `bolt`, `halo`, `aurora`, `portRipple` and `sweep`.

## Rules

- Write no code comments; names and small types carry the meaning.
- Stay at about 0% CPU when idle: no polling, timers or run loops while nothing happens. Power changes arrive through IOKit notifications. Animations are Core Animation layers rendered by the system, with no per-frame code.
- Add no third-party packages.
- Give every new settings field a default. `Config` decodes leniently and fills missing keys from `Config.defaults`, so old settings files keep working.
- Never rename sound ids, style ids or theme UUIDs, because user settings store them.

## Where things live

| Path | What |
|---|---|
| `Voltie/App` | App delegate, menu bar menu |
| `Voltie/Power` | Power monitoring, event detection, quiet mode (calls, screen sharing, full screen, schedule), launch at login |
| `Voltie/Config` | Settings model, color themes, sound themes, JSON store |
| `Voltie/Overlay` | Overlay windows, timeline, layer helpers |
| `Voltie/Overlay/Styles` | One file per animation style |
| `Voltie/Sound` | Sound library and player |
| `Voltie/UI` | Settings window panes and live preview stage |
| `scripts` | Sound and icon generators, demo video renderer |

## Common tasks

- **New animation style:** add a file in `Voltie/Overlay/Styles` conforming to `OverlayStyle`, then append it to `Styles.all`. See the README for a full example.
- **New color theme:** add a preset to `Theme.presets` in `Voltie/Config/Theme.swift` with a new fixed UUID.
- **New sound theme:** add four `<theme>_<event>` functions to `scripts/make_sound_themes.py`, add the id to `THEMES`, run it (needs NumPy), then add the theme to `SoundTheme.all`.
- **Change the defaults:** edit `EventConfig.defaults(for:)` and each style's `defaults`, and update the README table.
- **Demo video:** run `scripts/demo/render.sh`. It follows the event defaults.
