import AppKit
import Foundation

struct Config: Codable {
    var historyDirectory: String
    var fontName: String
    var fontSize: CGFloat
    var backgroundOpacity: Double

    static let shared: Config = {
        let configPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/inputbuffer/config.json")
        guard let data = try? Data(contentsOf: configPath),
              let config = try? JSONDecoder().decode(Config.self, from: data) else {
            return Config()
        }
        return config
    }()

    init(
        historyDirectory: String = "~/Dropbox/inputbuffer",
        fontName: String = "UDEV Gothic NF",
        fontSize: CGFloat = 20,
        backgroundOpacity: Double = 0.7
    ) {
        self.historyDirectory = historyDirectory
        self.fontName = fontName
        self.fontSize = fontSize
        self.backgroundOpacity = min(max(backgroundOpacity, 0), 1)
    }

    var historyDirectoryURL: URL {
        let expanded = NSString(string: historyDirectory).expandingTildeInPath
        return URL(fileURLWithPath: expanded)
    }

    var nsFont: NSFont {
        NSFont(name: fontName, size: fontSize)
            ?? NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
    }
}
