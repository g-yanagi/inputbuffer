import GameController
import Foundation

/// Detects a double-tap of the Control key on a hardware keyboard while the app
/// is foreground. Mirrors the macOS `KeyMonitor` double-Ctrl logic, but built on
/// the GameController framework since iOS has no global event tap.
///
/// Only works while QuickMemo is the active app — iOS forbids background/global
/// key monitoring.
final class CtrlMonitor {
    var onDoubleCtrl: (() -> Void)?

    private let threshold: TimeInterval
    private var lastCtrlReleaseTime: TimeInterval = 0
    private var otherKeyPressedSinceCtrlDown = false

    private static let modifierKeys: Set<GCKeyCode> = [
        .leftControl, .rightControl, .leftShift, .rightShift,
        .leftAlt, .rightAlt, .leftGUI, .rightGUI, .capsLock,
    ]

    init(threshold: TimeInterval = Config.shared.doubleCtrlInterval) {
        self.threshold = threshold

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardConnected),
            name: .GCKeyboardDidConnect,
            object: nil
        )

        if let input = GCKeyboard.coalesced?.keyboardInput {
            attach(input)
        }
    }

    @objc private func keyboardConnected(_ note: Notification) {
        if let input = (note.object as? GCKeyboard)?.keyboardInput {
            attach(input)
        }
    }

    private func attach(_ input: GCKeyboardInput) {
        input.keyChangedHandler = { [weak self] input, _, keyCode, pressed in
            self?.handle(keyCode: keyCode, pressed: pressed, input: input)
        }
    }

    private func handle(keyCode: GCKeyCode, pressed: Bool, input: GCKeyboardInput) {
        let isCtrl = (keyCode == .leftControl || keyCode == .rightControl)

        if !isCtrl {
            // A non-modifier keypress while Ctrl is held cancels the double-tap
            // (e.g. Ctrl+C), matching the macOS behavior.
            if pressed && !Self.modifierKeys.contains(keyCode) {
                otherKeyPressedSinceCtrlDown = true
            }
            return
        }

        if pressed {
            otherKeyPressedSinceCtrlDown = false
            return
        }

        // Ctrl released — reject if another modifier is currently held.
        let otherHeld =
            input.button(forKeyCode: .leftShift)?.isPressed == true ||
            input.button(forKeyCode: .rightShift)?.isPressed == true ||
            input.button(forKeyCode: .leftAlt)?.isPressed == true ||
            input.button(forKeyCode: .rightAlt)?.isPressed == true ||
            input.button(forKeyCode: .leftGUI)?.isPressed == true ||
            input.button(forKeyCode: .rightGUI)?.isPressed == true
        guard !otherHeld, !otherKeyPressedSinceCtrlDown else { return }

        let now = ProcessInfo.processInfo.systemUptime
        let elapsed = now - lastCtrlReleaseTime
        lastCtrlReleaseTime = now

        if elapsed < threshold {
            lastCtrlReleaseTime = 0 // prevent triple-tap from re-firing
            DispatchQueue.main.async { [weak self] in
                self?.onDoubleCtrl?()
            }
        }
    }
}
