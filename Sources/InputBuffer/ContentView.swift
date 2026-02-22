import SwiftUI

struct ContentView: View {
    @Binding var text: String
    @ObservedObject var historyStore: HistoryStore
    @StateObject private var inputMode = InputModeMonitor()

    private var cursorNSColor: NSColor {
        inputMode.isIMEActive ? NSColor.orange : NSColor.cyan
    }

    var body: some View {
        VStack(spacing: 0) {
            // Drag handle
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.secondary.opacity(0.4))
                .frame(width: 40, height: 6)
                .padding(.top, 8)
                .padding(.bottom, 4)

            BufferTextView(
                text: $text,
                cursorColor: cursorNSColor,
                historyStore: historyStore
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .background(
            VisualEffectBlur(
                material: .hudWindow,
                blendingMode: .behindWindow,
                opacity: Config.shared.backgroundOpacity
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct VisualEffectBlur: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    var opacity: Double = 1.0

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.alphaValue = CGFloat(opacity)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.alphaValue = CGFloat(opacity)
    }
}
