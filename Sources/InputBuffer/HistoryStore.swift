import Foundation

final class HistoryStore: ObservableObject {
    @Published private(set) var entries: [String] = []

    private static let directoryURL: URL = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Dropbox/inputbuffer")
    }()

    init() {
        loadAll()
    }

    func add(_ text: String) {
        entries.insert(text, at: 0)
    }

    private func loadAll() {
        let fm = FileManager.default
        let dirPath = Self.directoryURL.path

        guard fm.fileExists(atPath: dirPath),
              let files = try? fm.contentsOfDirectory(atPath: dirPath) else {
            return
        }

        // Filter .txt files and sort descending by filename (timestamp-based)
        let txtFiles = files.filter { $0.hasSuffix(".txt") }.sorted(by: >)

        entries = txtFiles.compactMap { filename in
            let url = Self.directoryURL.appendingPathComponent(filename)
            return try? String(contentsOf: url, encoding: .utf8)
        }
    }
}
