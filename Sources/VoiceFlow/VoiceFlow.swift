import AppKit
import SwiftUI

@main
struct VoiceFlowApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "VoiceFlow") {
                button.image = image
            } else {
                button.title = "VF"
            }
        }

        let menu = NSMenu()
        menu.addItem(withTitle: "VoiceFlow", action: nil, keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        let info = NSMenuItem(title: "Phase 1 — kein Hotkey, keine Aufnahme", action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Beenden", action: #selector(quit), keyEquivalent: "q")
        statusItem.menu = menu
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
