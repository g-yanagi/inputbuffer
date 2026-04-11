import AppKit
import Foundation

struct Config: Codable {
    var historyDirectory: String
    var fontName: String
    var fontSize: CGFloat
    var backgroundOpacity: Double
    var doubleCtrlInterval: Double
    var maxHistoryCount: Int

    static let shared: Config = {
        let configPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/quickmemo/config.json")
        guard let data = try? Data(contentsOf: configPath),
              let config = try? JSONDecoder().decode(Config.self, from: data) else {
            return Config()
        }
        return config
    }()

    init(
        historyDirectory: String = "~/quickmemo",
        fontName: String = "UDEV Gothic NF",
        fontSize: CGFloat = 20,
        backgroundOpacity: Double = 0.7,
        doubleCtrlInterval: Double = 0.3,
        maxHistoryCount: Int = 1000
    ) {
        self.historyDirectory = historyDirectory
        self.fontName = fontName
        self.fontSize = fontSize
        self.backgroundOpacity = min(max(backgroundOpacity, 0), 1)
        self.doubleCtrlInterval = max(doubleCtrlInterval, 0.05)
        self.maxHistoryCount = max(maxHistoryCount, 0)
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = Config()
        self.init(
            historyDirectory: (try c.decodeIfPresent(String.self, forKey: .historyDirectory)) ?? defaults.historyDirectory,
            fontName: (try c.decodeIfPresent(String.self, forKey: .fontName)) ?? defaults.fontName,
            fontSize: (try c.decodeIfPresent(CGFloat.self, forKey: .fontSize)) ?? defaults.fontSize,
            backgroundOpacity: (try c.decodeIfPresent(Double.self, forKey: .backgroundOpacity)) ?? defaults.backgroundOpacity,
            doubleCtrlInterval: (try c.decodeIfPresent(Double.self, forKey: .doubleCtrlInterval)) ?? defaults.doubleCtrlInterval,
            maxHistoryCount: (try c.decodeIfPresent(Int.self, forKey: .maxHistoryCount)) ?? defaults.maxHistoryCount
        )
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
