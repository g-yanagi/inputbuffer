import AppKit
import Foundation

struct Config: Codable {
    var historyDirectory: String
    var fontName: String
    var fontSize: CGFloat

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
        fontSize: CGFloat = 20
    ) {
        self.historyDirectory = historyDirectory
        self.fontName = fontName
        self.fontSize = fontSize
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
