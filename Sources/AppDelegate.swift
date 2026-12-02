import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var hotKey: HotKey!
    private var recorder: ShortcutRecorder?
    private let hud = HUD()
    private let defaults = UserDefaults.standard

    // MARK: - Réglages

    private enum Key {
        static let favA = "favoriteA", favAName = "favoriteAName"
        static let favB = "favoriteB", favBName = "favoriteBName"
        static let keyCode = "hotKeyCode", mods = "hotKeyModifiers"
        static let systemSounds = "includeSystemSounds", showHUD = "showHUD"
    }

    private var shortcut: Shortcut {
        get {
            guard defaults.object(forKey: Key.keyCode) != nil else { return .defaultF10 }
            return Shortcut(keyCode: UInt32(defaults.integer(forKey: Key.keyCode)),
                            carbonModifiers: UInt32(defaults.integer(forKey: Key.mods)))
        }
        set {
            defaults.set(Int(newValue.keyCode), forKey: Key.keyCode)
            defaults.set(Int(newValue.carbonModifiers), forKey: Key.mods)
        }
    }

    private var includeSystemSounds: Bool { defaults.object(forKey: Key.systemSounds) as? Bool ?? true }
    private var showHUD: Bool { defaults.object(forKey: Key.showHUD) as? Bool ?? true }

    // MARK: - Cycle de vie

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "arrow.left.arrow.right.circle", accessibilityDescription: "ToggleAudio")
            button.image?.isTemplate = true
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        hotKey = HotKey { [weak self] in self?.toggle() }
        registerHotKey()

        // Premier lancement : la sortie actuelle devient le favori 1.
        if defaults.string(forKey: Key.favA) == nil, let current = AudioManager.currentOutput() {
            setFavorite(Key.favA, Key.favAName, current)
        }
    }

    private func registerHotKey() {
        if !hotKey.register(shortcut) {
            hud.show(tr("Shortcut \(shortcut.displayString) unavailable (already in use?)", "Raccourci \(shortcut.displayString) indisponible (déjà utilisé ?)"))
        }
    }

    // MARK: - Bascule

    @objc private func toggle() {
        guard let uidA = defaults.string(forKey: Key.favA), let uidB = defaults.string(forKey: Key.favB) else {
            hud.show(tr("Pick your two favorite outputs in the menu", "Choisis tes deux sorties favorites dans le menu"))
            return
        }
        let current = AudioManager.currentOutput()
        let (targetUID, targetNameKey) = current?.uid == uidA ? (uidB, Key.favBName) : (uidA, Key.favAName)

        guard let target = AudioManager.device(withUID: targetUID) else {
            let name = defaults.string(forKey: targetNameKey) ?? tr("The favorite output", "La sortie favorite")
            hud.show(tr("\(name) is not available", "\(name) n'est pas disponible"))
            NSSound.beep()
            return
        }
        if AudioManager.setOutput(target, includeSystemSounds: includeSystemSounds) {
            if showHUD { hud.show("🔊 \(target.name)") }
        } else {
            hud.show(tr("Couldn't switch to \(target.name)", "Impossible de passer sur \(target.name)"))
        }
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let devices = AudioManager.outputDevices()
        let current = AudioManager.currentOutput()

        let currentItem = NSMenuItem(title: tr("Current output: ", "Sortie actuelle : ") + (current?.name ?? "—"), action: nil, keyEquivalent: "")
        currentItem.isEnabled = false
        menu.addItem(currentItem)
        menu.addItem(.separator())

        let toggleItem = NSMenuItem(title: tr("Toggle", "Basculer") + "  (\(shortcut.displayString))", action: #selector(toggle), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(.separator())

        menu.addItem(favoriteMenu(title: tr("Favorite 1", "Favori 1"), key: Key.favA, nameKey: Key.favAName, devices: devices))
        menu.addItem(favoriteMenu(title: tr("Favorite 2", "Favori 2"), key: Key.favB, nameKey: Key.favBName, devices: devices))

        let direct = NSMenuItem(title: tr("Choose output", "Choisir la sortie"), action: nil, keyEquivalent: "")
        let directMenu = NSMenu()
        for device in devices {
            let item = NSMenuItem(title: device.name, action: #selector(selectOutput(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = device.uid
            item.state = device.uid == current?.uid ? .on : .off
            directMenu.addItem(item)
        }
        direct.submenu = directMenu
        menu.addItem(direct)
        menu.addItem(.separator())

        let shortcutItem = NSMenuItem(title: tr("Change shortcut… (current: ", "Changer le raccourci… (actuel : ") + shortcut.displayString + ")",
                                      action: #selector(changeShortcut), keyEquivalent: "")
        shortcutItem.target = self
        menu.addItem(shortcutItem)

        menu.addItem(checkItem(tr("Also switch system sounds", "Basculer aussi les sons système"), on: includeSystemSounds, action: #selector(toggleSystemSounds)))
        menu.addItem(checkItem(tr("Show on-screen notification", "Afficher une notification à l'écran"), on: showHUD, action: #selector(toggleHUD)))
        if #available(macOS 13.0, *) {
            menu.addItem(checkItem(tr("Launch at login", "Lancer à l'ouverture de session"),
                                   on: SMAppService.mainApp.status == .enabled, action: #selector(toggleLaunchAtLogin)))
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: tr("Quit ToggleAudio", "Quitter ToggleAudio"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private func favoriteMenu(title: String, key: String, nameKey: String, devices: [AudioDevice]) -> NSMenuItem {
        let selectedUID = defaults.string(forKey: key)
        let selectedName = devices.first { $0.uid == selectedUID }?.name
            ?? defaults.string(forKey: nameKey).map { "\($0) " + tr("(disconnected)", "(déconnecté)") }
            ?? tr("not set", "non défini")
        let item = NSMenuItem(title: "\(title) : \(selectedName)", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for device in devices {
            let d = NSMenuItem(title: device.name, action: #selector(pickFavorite(_:)), keyEquivalent: "")
            d.target = self
            d.representedObject = [key, nameKey, device.uid, device.name]
            d.state = device.uid == selectedUID ? .on : .off
            sub.addItem(d)
        }
        item.submenu = sub
        return item
    }

    private func checkItem(_ title: String, on: Bool, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        return item
    }

    // MARK: - Actions

    @objc private func pickFavorite(_ sender: NSMenuItem) {
        guard let info = sender.representedObject as? [String], info.count == 4 else { return }
        defaults.set(info[2], forKey: info[0])
        defaults.set(info[3], forKey: info[1])
    }

    private func setFavorite(_ key: String, _ nameKey: String, _ device: AudioDevice) {
        defaults.set(device.uid, forKey: key)
        defaults.set(device.name, forKey: nameKey)
    }

    @objc private func selectOutput(_ sender: NSMenuItem) {
        guard let uid = sender.representedObject as? String, let device = AudioManager.device(withUID: uid) else { return }
        AudioManager.setOutput(device, includeSystemSounds: includeSystemSounds)
    }

    @objc private func toggleSystemSounds() { defaults.set(!includeSystemSounds, forKey: Key.systemSounds) }
    @objc private func toggleHUD() { defaults.set(!showHUD, forKey: Key.showHUD) }

    @objc private func toggleLaunchAtLogin() {
        guard #available(macOS 13.0, *) else { return }
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            hud.show(tr("Failed: ", "Échec : ") + error.localizedDescription)
        }
    }

    @objc private func changeShortcut() {
        hotKey.unregister() // pour pouvoir capturer la touche actuelle
        let recorder = ShortcutRecorder(current: shortcut) { [weak self] newShortcut in
            guard let self = self else { return }
            if let s = newShortcut { self.shortcut = s }
            self.registerHotKey()
            self.recorder = nil
        }
        self.recorder = recorder
        recorder.show()
    }
}
