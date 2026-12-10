# Contributing to Voltie

## Setup

You need macOS 13 or later and Xcode 16 or later. There are no packages or other dependencies. Clone the repo and open `Voltie.xcodeproj`, or build from the command line.

## Build

```sh
xcodebuild -project Voltie.xcodeproj -scheme Voltie -configuration Release -derivedDataPath build/DerivedData build
```

To run a preview at launch:

```sh
open build/DerivedData/Build/Products/Release/Voltie.app --args -previewEvent pluggedIn -previewStyle orbit
```

Quit any running copy of Voltie first. See [Testing with launch previews](README.md#testing-with-launch-previews) for every accepted value.

## Code style

- Swift 5 language mode with a macOS 13 deployment target. Gate newer APIs with `#available`.
- Keep types small and focused, with one animation style per file in `Voltie/Overlay/Styles/`.
- Don't write code comments. Names should carry the meaning. If something seems to need a comment, rename it or extract it.
- Keep idle CPU at zero:
  - No `Timer`, `DispatchSourceTimer`, `CADisplayLink` or polling loops. React to system notifications.
  - Build animations up front as `CAAnimation`s.
  - Release overlay and settings UI when you're done with them.
- Treat persisted identifiers as public API: style ids, sound ids, preset theme UUIDs and `Config` keys. Don't rename them.
- When you add a field to `Config`, also decode it in `Config.init(from:)` with a fallback to the default, so older settings files still load.
- Match the formatting of the surrounding code.

## Adding styles, themes and sounds

- Animation styles: [Adding an animation style](README.md#adding-an-animation-style)
- Themes: [Adding a theme](README.md#adding-a-theme)
- Sounds and the app icon: [Regenerating assets](README.md#regenerating-assets)

Don't hand-edit generated assets. Change the script and run it again.

## Pull request checklist

- [ ] The `xcodebuild` command above builds cleanly.
- [ ] The build adds no new compiler warnings.
- [ ] You previewed every style (`notchPop`, `portRipple`, `orbit`, `sweep`, `halo`), using launch previews or the preview buttons in Settings > Animations.
- [ ] Idle CPU stays at 0% in Activity Monitor.
- [ ] The change adds no code comments, timers or polling.
