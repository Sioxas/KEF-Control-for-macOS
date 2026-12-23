import SwiftUI
import Combine

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let control = Control()
    private var keys: Any?

    private var menuLanguage: AnyCancellable?

    private func updateMenu(_ language: Language) {
        let tr = language.text
        let menu = NSMenu()
        let edit = NSMenu(title:tr("Edit"))
        for (title, action, key) in [(tr("Cut"), #selector(NSText.cut(_:)), "x"),
                                     (tr("Copy"), #selector(NSText.copy(_:)), "c"),
                                     (tr("Paste"), #selector(NSText.paste(_:)), "v"),
                                     (tr("Select All"), #selector(NSText.selectAll(_:)), "a")] {
            edit.addItem(withTitle:title,action:action,keyEquivalent:key)
        }
        let item = menu.addItem(withTitle:tr("Edit"), action:nil, keyEquivalent:"")
        item.submenu = edit
        NSApp.mainMenu = menu
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuLanguage = control.$language.sink { [weak self] language in
            self?.updateMenu(language)
        }
        statusItem = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        if let button = statusItem.button {
            let glyph = NSImage(systemSymbolName:"hifispeaker.2.fill",accessibilityDescription:"KEF Control")
            glyph?.isTemplate = true
            button.image = glyph
            if glyph == nil { button.title = "K" }
            button.toolTip = "KEF Control"
            button.target = self
            button.action = #selector(toggle)
            button.sendAction(on:[.leftMouseUp,.rightMouseUp])
        }
        popover.behavior = .transient
        popover.appearance = NSAppearance(named:.darkAqua)
        popover.contentViewController = NSHostingController(rootView:Panel(control:control))
        popover.contentSize = NSSize(width:344,height:426)
        popover.delegate = self
        keys = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] event in
            guard let self, self.popover.isShown else { return event }
            if event.keyCode == 53 { self.popover.performClose(nil); return nil }
            if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "q" {
                NSApp.terminate(nil); return nil
            }
            guard !self.control.settings, let state = self.control.reading,
                  event.modifierFlags.intersection([.command,.control,.option]).isEmpty else { return event }
            switch event.keyCode {
            case 123,125: self.control.adjust(state.volume - 1)
            case 124,126: self.control.adjust(state.volume + 1)
            case 46: if !event.isARepeat { self.control.toggleMute() }
            default: return event
            }
            return nil
        }
        DispatchQueue.main.async { self.present() }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        present()
        return true
    }
    @objc private func toggle() {
        if popover.isShown { popover.performClose(nil) } else { present() }
    }
    private func present() {
        guard !popover.isShown, let button = statusItem.button else { return }
        control.show()
        NSApp.activate(ignoringOtherApps:true)
        popover.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        popover.contentViewController?.view.window?.makeKey()
    }
    func popoverDidClose(_ notification: Notification) { control.hide() }
}

@main struct MenuApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}
