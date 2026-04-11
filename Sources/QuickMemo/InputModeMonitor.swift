import AppKit
import Carbon
import Combine

final class InputModeMonitor: ObservableObject {
    @Published var isIMEActive: Bool = false

    init() {
        updateInputMode()

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(inputSourceChanged),
            name: NSNotification.Name("com.apple.Carbon.TISNotifySelectedKeyboardInputSourceChanged"),
            object: nil
        )
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func inputSourceChanged(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.updateInputMode()
        }
    }

    private func updateInputMode() {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
            isIMEActive = false
            return
        }
        let inputSourceID = Unmanaged<CFString>.fromOpaque(idPtr).takeUnretainedValue() as String
        // com.apple.keylayout.* = direct keyboard layouts (ABC, US, etc.)
        // Anything else (e.g. com.apple.inputmethod.Kotoeri.*) = IME active
        isIMEActive = !inputSourceID.contains("com.apple.keylayout.")
    }
}
