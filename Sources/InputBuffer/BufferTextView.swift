import AppKit
import SwiftUI

struct BufferTextView: NSViewRepresentable {
    @Binding var text: String
    var cursorColor: NSColor
    var historyStore: HistoryStore

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        let textView = BufferNSTextView()
        textView.delegate = context.coordinator
        let font = NSFont(name: "UDEV Gothic NF", size: 20)
            ?? NSFont.monospacedSystemFont(ofSize: 20, weight: .regular)
        textView.font = font
        textView.textColor = .white
        textView.backgroundColor = .clear
        textView.drawsBackground = false
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.insertionPointColor = cursorColor
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.typingAttributes = [
            .foregroundColor: NSColor.white,
            .font: font
        ]

        // Let the text view resize with the scroll view's width
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.lineBreakMode = .byWordWrapping
        // Allow unlimited vertical growth
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.minSize = NSSize(width: 0, height: 0)

        textView.coordinator = context.coordinator
        context.coordinator.textView = textView

        scrollView.documentView = textView

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }

        textView.insertionPointColor = cursorColor
        textView.setNeedsDisplay(textView.bounds)

        // Avoid feedback loop: only update if the user text differs
        let currentUserText = context.coordinator.userText
        if currentUserText != text {
            context.coordinator.updatingFromBinding = true
            context.coordinator.userText = text
            context.coordinator.ghostSuffix = ""
            context.coordinator.ghostMatchText = nil
            context.coordinator.matches = []
            context.coordinator.matchIndex = -1
            textView.string = text
            context.coordinator.updatingFromBinding = false
            context.coordinator.updateGhostText(in: textView)
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: BufferTextView
        weak var textView: BufferNSTextView?
        var userText: String = ""
        /// The raw string appended to textStorage as ghost
        var ghostSuffix: String = ""
        /// The full matched entry text — used by Tab to replace user text
        var ghostMatchText: String?
        var updatingFromBinding = false
        var updatingGhost = false

        /// All fuzzy match candidates for the current userText
        var matches: [FuzzyMatcher.Match] = []
        /// Current candidate index within matches (-1 = no selection / empty)
        var matchIndex: Int = -1

        init(_ parent: BufferTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard !updatingFromBinding, !updatingGhost,
                  let textView = notification.object as? NSTextView else { return }

            // Strip ghost text to get actual user input
            let fullString = textView.string
            if !ghostSuffix.isEmpty && fullString.hasSuffix(ghostSuffix) {
                userText = String(fullString.dropLast(ghostSuffix.count))
            } else {
                userText = fullString
                ghostSuffix = ""
                ghostMatchText = nil
            }

            parent.text = userText

            // Recompute candidates on every text change
            recomputeMatches()
            showCurrentMatch(in: textView)
        }

        /// Rebuild the candidate list for the current userText and reset to index 0.
        func recomputeMatches() {
            if userText.isEmpty {
                matches = []
                matchIndex = -1
            } else {
                matches = FuzzyMatcher.allMatches(
                    query: userText,
                    entries: parent.historyStore.entries,
                    prefixOnly: false
                )
                matchIndex = matches.isEmpty ? -1 : 0
            }
        }

        /// Display the candidate at `matchIndex` as ghost text (or clear ghost if none).
        func showCurrentMatch(in textView: NSTextView) {
            updatingGhost = true
            defer { updatingGhost = false }

            let storage = textView.textStorage!
            let font = textView.font ?? NSFont.monospacedSystemFont(ofSize: 20, weight: .regular)
            let whiteAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.white, .font: font
            ]

            // Remove old ghost
            if !ghostSuffix.isEmpty {
                let fullLen = storage.length
                let ghostLen = (ghostSuffix as NSString).length
                if fullLen >= ghostLen {
                    storage.deleteCharacters(in: NSRange(location: fullLen - ghostLen, length: ghostLen))
                }
                ghostSuffix = ""
                ghostMatchText = nil
            }

            // Ensure user text has correct attributes (white)
            let userLen = (userText as NSString).length
            if userLen > 0 && storage.length >= userLen {
                storage.setAttributes(whiteAttr, range: NSRange(location: 0, length: userLen))
            }

            // Only show ghost when cursor is at the end of user text
            let cursorPos = textView.selectedRange().location
            guard cursorPos == userLen, matchIndex >= 0, matchIndex < matches.count else {
                textView.typingAttributes = whiteAttr
                return
            }

            let matchText = matches[matchIndex].text
            let ghostAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.gray.withAlphaComponent(0.5),
                .font: font
            ]

            let isPrefix = matchText.lowercased().hasPrefix(userText.lowercased())
                && matchText.count > userText.count

            if isPrefix {
                let suffix = String(matchText[matchText.index(matchText.startIndex, offsetBy: userText.count)...])
                ghostSuffix = suffix
                ghostMatchText = matchText
                storage.append(NSAttributedString(string: suffix, attributes: ghostAttr))
            } else {
                let indicator = " \u{2192} " + matchText
                ghostSuffix = indicator
                ghostMatchText = matchText
                storage.append(NSAttributedString(string: indicator, attributes: ghostAttr))
            }

            textView.setSelectedRange(NSRange(location: userLen, length: 0))
            textView.typingAttributes = whiteAttr
        }

        /// Called by updateNSView — recomputes matches and shows ghost.
        func updateGhostText(in textView: NSTextView) {
            recomputeMatches()
            showCurrentMatch(in: textView)
        }

        /// Cycle to the next (+1) or previous (-1) candidate. Returns true if handled.
        func cycleMatch(delta: Int, in textView: BufferNSTextView) -> Bool {
            guard !matches.isEmpty else { return false }
            let newIndex = matchIndex + delta
            guard newIndex >= 0, newIndex < matches.count else { return false }
            matchIndex = newIndex
            showCurrentMatch(in: textView)
            return true
        }

        func acceptGhost(in textView: BufferNSTextView) -> Bool {
            guard let matchText = ghostMatchText, !ghostSuffix.isEmpty else { return false }

            updatingGhost = true
            defer { updatingGhost = false }

            userText = matchText
            ghostSuffix = ""
            ghostMatchText = nil
            matches = []
            matchIndex = -1

            let font = textView.font ?? NSFont.monospacedSystemFont(ofSize: 20, weight: .regular)
            let storage = textView.textStorage!
            let normalAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.white,
                .font: font
            ]
            storage.replaceCharacters(
                in: NSRange(location: 0, length: storage.length),
                with: NSAttributedString(string: matchText, attributes: normalAttr)
            )
            textView.setSelectedRange(NSRange(location: (matchText as NSString).length, length: 0))
            textView.typingAttributes = normalAttr

            parent.text = matchText
            return true
        }
    }
}

// MARK: - Custom NSTextView subclass for Tab interception + auto first responder

final class BufferNSTextView: NSTextView {
    weak var coordinator: BufferTextView.Coordinator?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            DispatchQueue.main.async { [weak self] in
                self?.window?.makeFirstResponder(self)
            }
        }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.contains(.command) else {
            return super.performKeyEquivalent(with: event)
        }
        switch event.charactersIgnoringModifiers {
        case "v": pasteAsPlainText(nil); return true
        case "c": copy(nil); return true
        case "x": cut(nil); return true
        case "a": selectAll(nil); return true
        case "z":
            if event.modifierFlags.contains(.shift) {
                undoManager?.redo()
            } else {
                undoManager?.undo()
            }
            return true
        default:
            return super.performKeyEquivalent(with: event)
        }
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        // Tab — accept ghost
        if event.keyCode == 48 {
            if let coord = coordinator, coord.acceptGhost(in: self) {
                return
            }
        }

        // Down arrow or Ctrl-N — next candidate
        if event.keyCode == 125 /* Down */ ||
           (flags == .control && event.charactersIgnoringModifiers == "n") {
            if let coord = coordinator, coord.cycleMatch(delta: 1, in: self) {
                return
            }
        }

        // Up arrow or Ctrl-P — previous candidate
        if event.keyCode == 126 /* Up */ ||
           (flags == .control && event.charactersIgnoringModifiers == "p") {
            if let coord = coordinator, coord.cycleMatch(delta: -1, in: self) {
                return
            }
        }

        super.keyDown(with: event)
    }
}
