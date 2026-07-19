import UIKit

/// iOS-side configuration. Kept intentionally minimal — the macOS app reads a
/// JSON config file, but on iPad we ship sensible defaults.
struct Config {
    var fontSize: CGFloat = 20
    var doubleCtrlInterval: Double = 0.3
    var maxHistoryCount: Int = 1000

    static let shared = Config()

    var uiFont: UIFont {
        UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
    }

    /// The app's Documents directory. With `UIFileSharingEnabled` +
    /// `LSSupportsOpeningDocumentsInPlace`, it shows as "On My iPad/QuickMemo"
    /// in the Files app.
    var historyDirectoryURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}
