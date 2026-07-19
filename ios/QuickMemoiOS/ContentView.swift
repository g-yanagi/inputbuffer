import SwiftUI

struct ContentView: View {
    @StateObject private var store = MemoStore()
    @State private var text = ""
    @State private var ctrlMonitor = CtrlMonitor()

    var body: some View {
        BufferTextView(text: $text, store: store, onCommit: commit)
            .padding(12)
            .background(BlurView(style: .systemChromeMaterialDark).ignoresSafeArea())
            .onAppear { ctrlMonitor.onDoubleCtrl = commit }
    }

    /// Copy to clipboard, persist, and clear — ready for the next memo.
    private func commit() {
        let content = text
        guard !content.isEmpty else { return }
        ClipboardService.copy(content)
        store.save(content)
        text = ""
    }
}

struct BlurView: UIViewRepresentable {
    let style: UIBlurEffect.Style

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {}
}
