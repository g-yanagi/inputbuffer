import SwiftUI
import UIKit

/// UITextView-backed buffer with fuzzy-completion ghost text. Port of the macOS
/// `BufferTextView`. Tab accepts the current candidate; Ctrl-N / Ctrl-P cycle
/// through candidates.
struct BufferTextView: UIViewRepresentable {
    @Binding var text: String
    var store: MemoStore
    var onCommit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = BufferUITextView()
        tv.delegate = context.coordinator
        tv.font = Config.shared.uiFont
        tv.textColor = .white
        tv.backgroundColor = .clear
        tv.tintColor = .cyan
        tv.isScrollEnabled = true
        tv.autocorrectionType = .no
        tv.autocapitalizationType = .none
        tv.smartQuotesType = .no
        tv.smartDashesType = .no
        tv.smartInsertDeleteType = .no
        tv.spellCheckingType = .no
        tv.keyboardAppearance = .dark
        tv.textContainerInset = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)

        tv.coordinator = context.coordinator
        context.coordinator.textView = tv

        // Auto-focus so the user can type the instant the app appears.
        DispatchQueue.main.async { tv.becomeFirstResponder() }
        return tv
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        let coord = context.coordinator
        // Avoid feedback loop: only update if the user text differs.
        if coord.userText != text {
            coord.updatingFromBinding = true
            coord.userText = text
            coord.ghostSuffix = ""
            coord.ghostMatchText = nil
            coord.matches = []
            coord.matchIndex = -1
            textView.text = text
            coord.updatingFromBinding = false
            coord.updateGhostText(in: textView)
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: BufferTextView
        weak var textView: BufferUITextView?
        var userText: String = ""
        /// The raw string appended to textStorage as ghost.
        var ghostSuffix: String = ""
        /// The full matched entry text — used by Tab to replace user text.
        var ghostMatchText: String?
        var updatingFromBinding = false
        var updatingGhost = false

        var matches: [FuzzyMatcher.Match] = []
        var matchIndex: Int = -1

        init(_ parent: BufferTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            guard !updatingFromBinding, !updatingGhost else { return }

            let fullString = textView.text ?? ""
            if !ghostSuffix.isEmpty && fullString.hasSuffix(ghostSuffix) {
                userText = String(fullString.dropLast(ghostSuffix.count))
            } else {
                userText = fullString
                ghostSuffix = ""
                ghostMatchText = nil
            }

            parent.text = userText

            recomputeMatches()
            showCurrentMatch(in: textView)
        }

        func recomputeMatches() {
            if userText.isEmpty {
                matches = []
                matchIndex = -1
            } else {
                matches = FuzzyMatcher.allMatches(
                    query: userText,
                    entries: parent.store.entries,
                    prefixOnly: false
                )
                matchIndex = matches.isEmpty ? -1 : 0
            }
        }

        func showCurrentMatch(in textView: UITextView) {
            updatingGhost = true
            defer { updatingGhost = false }

            let storage = textView.textStorage
            let font = textView.font ?? Config.shared.uiFont
            let whiteAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white, .font: font,
            ]

            // Remove old ghost.
            if !ghostSuffix.isEmpty {
                let fullLen = storage.length
                let ghostLen = (ghostSuffix as NSString).length
                if fullLen >= ghostLen {
                    storage.deleteCharacters(in: NSRange(location: fullLen - ghostLen, length: ghostLen))
                }
                ghostSuffix = ""
                ghostMatchText = nil
            }

            // Ensure user text has correct attributes (white).
            let userLen = (userText as NSString).length
            if userLen > 0 && storage.length >= userLen {
                storage.setAttributes(whiteAttr, range: NSRange(location: 0, length: userLen))
            }

            // Only show ghost when cursor is at the end of user text.
            let cursorPos = textView.selectedRange.location
            guard cursorPos == userLen, matchIndex >= 0, matchIndex < matches.count else {
                textView.typingAttributes = whiteAttr
                return
            }

            let matchText = matches[matchIndex].text
            let ghostAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.gray.withAlphaComponent(0.5),
                .font: font,
            ]

            let isPrefix = matchText.lowercased().hasPrefix(userText.lowercased())
                && matchText.count > userText.count

            if isPrefix {
                ghostSuffix = String(matchText[matchText.index(matchText.startIndex, offsetBy: userText.count)...])
            } else {
                ghostSuffix = " \u{2192} " + matchText
            }
            ghostMatchText = matchText
            storage.append(NSAttributedString(string: ghostSuffix, attributes: ghostAttr))

            textView.selectedRange = NSRange(location: userLen, length: 0)
            textView.typingAttributes = whiteAttr
        }

        func updateGhostText(in textView: UITextView) {
            recomputeMatches()
            showCurrentMatch(in: textView)
        }

        @discardableResult
        func cycleMatch(delta: Int) -> Bool {
            guard !matches.isEmpty, let textView = textView else { return false }
            let newIndex = matchIndex + delta
            guard newIndex >= 0, newIndex < matches.count else { return false }
            matchIndex = newIndex
            showCurrentMatch(in: textView)
            return true
        }

        @discardableResult
        func acceptGhost() -> Bool {
            guard let matchText = ghostMatchText, !ghostSuffix.isEmpty, let textView = textView else {
                return false
            }

            updatingGhost = true
            defer { updatingGhost = false }

            userText = matchText
            ghostSuffix = ""
            ghostMatchText = nil
            matches = []
            matchIndex = -1

            let font = textView.font ?? Config.shared.uiFont
            let normalAttr: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white, .font: font,
            ]
            textView.textStorage.setAttributedString(
                NSAttributedString(string: matchText, attributes: normalAttr)
            )
            textView.selectedRange = NSRange(location: (matchText as NSString).length, length: 0)
            textView.typingAttributes = normalAttr

            parent.text = matchText
            return true
        }
    }
}

// MARK: - Custom UITextView subclass for hardware-keyboard shortcuts

final class BufferUITextView: UITextView {
    weak var coordinator: BufferTextView.Coordinator?

    override var keyCommands: [UIKeyCommand]? {
        let commands = [
            UIKeyCommand(input: "\t", modifierFlags: [], action: #selector(acceptGhostCommand)),
            UIKeyCommand(input: "n", modifierFlags: .control, action: #selector(nextMatchCommand)),
            UIKeyCommand(input: "p", modifierFlags: .control, action: #selector(prevMatchCommand)),
            UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escapeCommand)),
        ]
        commands.forEach { $0.wantsPriorityOverSystemBehavior = true }
        return commands
    }

    @objc private func acceptGhostCommand() {
        if coordinator?.acceptGhost() == true { return }
        insertText("\t")
    }

    @objc private func nextMatchCommand() {
        coordinator?.cycleMatch(delta: 1)
    }

    @objc private func prevMatchCommand() {
        coordinator?.cycleMatch(delta: -1)
    }

    @objc private func escapeCommand() {
        coordinator?.parent.onCommit()
    }
}
