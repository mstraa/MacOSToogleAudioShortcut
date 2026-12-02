import AppKit
import Carbon

/// Petite fenêtre qui capture la prochaine combinaison de touches.
final class ShortcutRecorder: NSObject, NSWindowDelegate {
    private let window: NSPanel
    private let label = NSTextField(labelWithString: "")
    private let hint = NSTextField(labelWithString: "")
    private var monitor: Any?
    private var completion: ((Shortcut?) -> Void)?

    init(current: Shortcut, completion: @escaping (Shortcut?) -> Void) {
        self.completion = completion
        window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 360, height: 140),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init()
        window.title = tr("New shortcut", "Nouveau raccourci")
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.level = .floating

        label.stringValue = tr("Press the new key combination…", "Appuie sur la nouvelle combinaison…")
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.alignment = .center
        hint.stringValue = tr("Current: ", "Actuel : ") + current.displayString + tr("  ·  Esc to cancel", "  ·  Échap pour annuler")
        hint.textColor = .secondaryLabelColor
        hint.alignment = .center

        let stack = NSStackView(views: [label, hint])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: content.leadingAnchor, constant: 16),
        ])
    }

    func show() {
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return nil // on avale la touche
        }
    }

    private func handle(_ event: NSEvent) {
        let shortcut = Shortcut(event: event)
        if event.keyCode == UInt16(kVK_Escape) && shortcut.carbonModifiers == 0 {
            finish(nil)
            return
        }
        let strongMods = UInt32(cmdKey | optionKey | controlKey)
        guard shortcut.isFunctionKey || shortcut.carbonModifiers & strongMods != 0 else {
            hint.stringValue = tr("Use an F1–F20 key, or add ⌘, ⌥ or ⌃", "Utilise une touche F1–F20, ou ajoute ⌘, ⌥ ou ⌃")
            hint.textColor = .systemRed
            return
        }
        finish(shortcut)
    }

    private func finish(_ shortcut: Shortcut?) {
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
        let done = completion
        completion = nil
        window.orderOut(nil)
        done?(shortcut)
    }

    func windowWillClose(_ notification: Notification) {
        if completion != nil { finish(nil) }
    }
}
