import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let keyMonitor = KeyMonitor()
    private let windowManager = WindowManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupStatusBar()
        setupKeyMonitor()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "text.cursor",
                accessibilityDescription: "InputBuffer"
            )
        }

        let menu = NSMenu()
        menu.addItem(
            NSMenuItem(
                title: "Open Buffer",
                action: #selector(openBuffer),
                keyEquivalent: ""
            )
        )
        menu.addItem(.separator())
        menu.addItem(
            NSMenuItem(
                title: "Quit InputBuffer",
                action: #selector(quitApp),
                keyEquivalent: "q"
            )
        )

        statusItem.menu = menu
    }

    private func setupKeyMonitor() {
        keyMonitor.onDoubleCtrl = { [weak self] in
            self?.windowManager.toggleWindow()
        }

        if !keyMonitor.start() {
            // CGEventTap requires Input Monitoring permission.
            // Menu bar operation still works as a fallback.
        }
    }

    @objc private func openBuffer() {
        windowManager.showWindow()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
