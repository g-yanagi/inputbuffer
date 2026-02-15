import AppKit
import SwiftUI

final class WindowManager {
    private var panel: FloatingPanel?
    private var text: String = ""
    private var savedText: String = ""
    private var closeObserver: NSObjectProtocol?
    private var previousApp: NSRunningApplication?
    private let historyStore = HistoryStore()
    /// Set to true when closeWindow() handles the close, so the observer skips.
    private var closedByToggle = false

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func toggleWindow() {
        if isVisible {
            closeWindow()
        } else {
            showWindow()
        }
    }

    func showWindow() {
        previousApp = NSWorkspace.shared.frontmostApplication
        text = savedText

        let panelWidth: CGFloat = 800
        let panelHeight: CGFloat = 400

        // Position on the screen where the mouse cursor is
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens[0]

        let screenFrame = screen.visibleFrame
        let x = screenFrame.midX - panelWidth / 2
        let y = screenFrame.midY - panelHeight / 2
        let rect = NSRect(x: x, y: y, width: panelWidth, height: panelHeight)

        if let existing = panel {
            existing.setFrame(rect, display: true)
        } else {
            let p = FloatingPanel(contentRect: rect)
            setupCloseObserver(for: p)
            panel = p
        }

        let binding = Binding<String>(
            get: { [weak self] in self?.text ?? "" },
            set: { [weak self] in self?.text = $0 }
        )

        let hostView = NSHostingView(rootView: ContentView(text: binding, historyStore: historyStore))
        panel!.contentView = hostView

        panel!.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func closeWindow() {
        guard let panel = panel, panel.isVisible else { return }

        // Copy to clipboard and save to file if there's text
        let content = text
        if !content.isEmpty {
            ClipboardService.copy(content)
            FileService.save(content, historyStore: historyStore)
        }

        // Save for restoration on next open (Ctrl×2 path)
        savedText = content
        text = ""

        // Mark so the close observer skips (already handled here)
        closedByToggle = true
        panel.close()
        restoreFocus()
    }

    private func setupCloseObserver(for panel: FloatingPanel) {
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }

            // Ctrl×2 path already handled everything in closeWindow()
            if self.closedByToggle {
                self.closedByToggle = false
                return
            }

            // Escape path: copy, save, clear, and don't restore next time
            let content = self.text
            if !content.isEmpty {
                ClipboardService.copy(content)
                FileService.save(content, historyStore: self.historyStore)
                self.text = ""
            }
            self.savedText = ""
            self.restoreFocus()
        }
    }

    private func restoreFocus() {
        if let app = previousApp {
            app.activate()
            previousApp = nil
        } else {
            NSApp.deactivate()
        }
    }
}
