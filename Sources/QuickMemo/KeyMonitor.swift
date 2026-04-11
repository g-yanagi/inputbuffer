import CoreGraphics
import Foundation

final class KeyMonitor {
    fileprivate var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var lastCtrlReleaseTime: TimeInterval = 0
    private var otherKeyPressedSinceCtrlDown = false
    private let threshold: TimeInterval = Config.shared.doubleCtrlInterval
    var onDoubleCtrl: (() -> Void)?

    func start() -> Bool {
        let eventMask: CGEventMask = (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: keyMonitorCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    fileprivate func handleEvent(_ type: CGEventType, event: CGEvent) {
        if type == .keyDown {
            otherKeyPressedSinceCtrlDown = true
            return
        }

        guard type == .flagsChanged else { return }

        let flags = event.flags
        let isCtrlDown = flags.contains(.maskControl)

        if isCtrlDown {
            // Ctrl pressed down — reset the "other key" tracker
            otherKeyPressedSinceCtrlDown = false
            return
        }

        // Ctrl released
        // Ignore if other modifier keys are held
        let otherModifiers: CGEventFlags = [.maskShift, .maskAlternate, .maskCommand]
        guard flags.intersection(otherModifiers).isEmpty else { return }

        // Ignore if another key was pressed while Ctrl was held (e.g. Ctrl+C)
        guard !otherKeyPressedSinceCtrlDown else { return }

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

private func keyMonitorCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo = userInfo else {
        return Unmanaged.passRetained(event)
    }

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        // Re-enable the tap
        let monitor = Unmanaged<KeyMonitor>.fromOpaque(userInfo).takeUnretainedValue()
        if let tap = monitor.eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
        return Unmanaged.passRetained(event)
    }

    let monitor = Unmanaged<KeyMonitor>.fromOpaque(userInfo).takeUnretainedValue()
    monitor.handleEvent(type, event: event)
    return Unmanaged.passRetained(event)
}
