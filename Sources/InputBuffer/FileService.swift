import Foundation

enum FileService {
    private static let directoryURL: URL = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Dropbox/inputbuffer")
    }()

    static func save(_ text: String, historyStore: HistoryStore? = nil) {
        let fm = FileManager.default
        if !fm.fileExists(atPath: directoryURL.path) {
            try? fm.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let filename = formatter.string(from: Date()) + ".txt"
        let fileURL = directoryURL.appendingPathComponent(filename)

        try? text.write(to: fileURL, atomically: true, encoding: .utf8)

        historyStore?.add(text)
    }
}
