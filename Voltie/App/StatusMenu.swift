import AppKit
import Combine

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private unowned let app: AppController
    private var iconSubscription: AnyCancellable?

    init(app: AppController) {
        self.app = app
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        iconSubscription = app.store.$config
            .map(\.menuIcon)
            .removeDuplicates()
            .sink { [weak self] in self?.setIcon($0) }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let config = app.store.config
        let store = app.store
        let app = app
        menu.removeAllItems()
        menu.addItem(submenu("Preview", PowerEvent.allCases.map { event in
            MenuAction(event.title, symbol: event.symbol) { app.preview(event) }
        }))
        menu.addItem(submenu("Animation", Styles.all.map { style in
            MenuAction(style.name, symbol: style.symbol, checked: config.sharedStyle == style.id) {
                store.config.setStyleForAllEvents(style.id)
            }
        }))
        menu.addItem(submenu("Theme", config.themes.map { theme in
            MenuAction(theme.name, checked: theme.id == config.activeTheme) {
                store.config.activeTheme = theme.id
            }
        }))
        menu.addItem(submenu("Sound Theme", SoundTheme.all.map { theme in
            MenuAction(theme.name, checked: config.soundTheme == theme) {
                store.config.applySoundTheme(theme)
                if let url = store.config.soundURL(theme.sounds[.pluggedIn]) {
                    app.playSound(url)
                }
            }
        }))
        menu.addItem(MenuAction("Mute Sounds", checked: config.audio.muted) {
            store.config.audio.muted.toggle()
        })
        menu.addItem(.separator())
        menu.addItem(MenuAction("Settings…", key: ",") { app.openSettings() })
        menu.addItem(MenuAction("Quit Voltie", key: "q") { NSApp.terminate(nil) })
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach { menu.addItem($0) }
        parent.submenu = menu
        return parent
    }

    private func setIcon(_ symbol: String) {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Voltie")
            ?? NSImage(systemSymbolName: Config.menuIcons[0], accessibilityDescription: "Voltie")
        image?.isTemplate = true
        item.button?.image = image
    }
}

final class MenuAction: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, symbol: String? = nil, key: String = "", checked: Bool = false, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
        state = checked ? .on : .off
        image = symbol.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError()
    }

    @objc private func fire() {
        handler()
    }
}
