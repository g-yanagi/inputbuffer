import Foundation
import Combine

/// Persists memos as timestamped .txt files and exposes them as fuzzy-completion
/// history. Combines the roles of the macOS `FileService` + `HistoryStore`.
final class MemoStore: ObservableObject {
    @Published private(set) var entries: [String] = []

    private let directoryURL = Config.shared.historyDirectoryURL
    private let maxHistoryCount = Config.shared.maxHistoryCount

    init() {
        loadAll()
    }

    func save(_ text: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let filename = formatter.string(from: Date()) + ".txt"
        let fileURL = directoryURL.appendingPathComponent(filename)

        try? Data(text.utf8).write(to: fileURL, options: .atomic)

        pruneOldFiles()
        entries.insert(text, at: 0)
    }

    private func loadAll() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: directoryURL.path) else { return }

        // Filter .txt files and sort descending by filename (timestamp-based).
        let txtFiles = files.filter { $0.hasSuffix(".txt") }.sorted(by: >)

        entries = txtFiles.compactMap { name in
            try? String(contentsOf: directoryURL.appendingPathComponent(name), encoding: .utf8)
        }
    }

    private func pruneOldFiles() {
        guard maxHistoryCount > 0 else { return }
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: directoryURL.path) else { return }
        let txtFiles = files.filter { $0.hasSuffix(".txt") }.sorted(by: >)
        guard txtFiles.count > maxHistoryCount else { return }
        for name in txtFiles[maxHistoryCount...] {
            try? fm.removeItem(at: directoryURL.appendingPathComponent(name))
        }
    }
}
