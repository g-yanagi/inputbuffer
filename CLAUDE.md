# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

QuickMemo is a macOS menu bar utility (Swift/AppKit + SwiftUI). Double-tap Ctrl to open a floating text buffer; press Escape to close it and copy contents to clipboard. On close, the buffer contents are persisted to `~/quickmemo/` (configurable) as a timestamped plaintext file with `0600` permissions, and used as fuzzy-completion history on the next open.

## Build & Run

```bash
swift build
.build/debug/QuickMemo
```

No tests exist yet. No linter is configured.

## Architecture

**AppKit-based bootstrap** (`main.swift`), not SwiftUI `@main App`. This is intentional — the app needs `CGEventTap`, custom `NSPanel`, and `.accessory` activation policy which require direct AppKit control.

**Ownership chain:** `main.swift` → `AppDelegate` → owns `KeyMonitor` + `WindowManager`. `WindowManager` owns `FloatingPanel` and manages the text state + clipboard copy lifecycle.

**Key flow — close/copy:**
- **Escape path:** `FloatingPanel.cancelOperation` → `panel.close()` → `willCloseNotification` observer in `WindowManager` copies text then clears it
- **Ctrl×2 toggle path:** `WindowManager.closeWindow()` copies text, clears it, *then* calls `panel.close()` — the observer sees empty text and skips (prevents double-copy)

**KeyMonitor** uses a C-function `CGEventTap` callback that accesses the `KeyMonitor` instance via `Unmanaged` pointer. The `eventTap` property must be `fileprivate` (not `private`) so the file-level callback function can re-enable the tap on timeout. Detection logic: monitors `.flagsChanged` + `.keyDown`, fires only on Ctrl release within the `doubleCtrlInterval` window (default 300ms, configurable) of a prior Ctrl release, rejects if other keys/modifiers were involved.

**FloatingPanel** is an `NSPanel` subclass with `.nonactivatingPanel` + `.borderless` style. It overrides `canBecomeKey`/`canBecomeMain` to accept keyboard input despite being borderless.

## Info.plist Embedding

`Resources/Info.plist` is embedded into the binary via `-sectcreate` linker flags in `Package.swift` (passed through `-Xlinker`). This sets `LSUIElement=true` to hide from Dock.

## Permissions

`CGEventTap` requires **Input Monitoring** permission (System Settings → Privacy & Security). If not granted, `KeyMonitor.start()` returns `false` and the app falls back to menu bar–only operation.
