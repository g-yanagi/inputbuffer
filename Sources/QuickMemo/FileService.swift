import Foundation

enum FileService {
    private static let directoryURL: URL = Config.shared.historyDirectoryURL

    static func save(_ text: String, historyStore: HistoryStore? = nil) {
        let fm = FileManager.default
        ensureDirectory(fm: fm)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let filename = formatter.string(from: Date()) + ".txt"
        let fileURL = directoryURL.appendingPathComponent(filename)

        let data = Data(text.utf8)
        fm.createFile(
            atPath: fileURL.path,
            contents: data,
            attributes: [.posixPermissions: 0o600]
        )

        pruneOldFiles(fm: fm)
        historyStore?.add(text)
    }

    static func ensureDirectory(fm: FileManager = .default) {
        let path = directoryURL.path
        if !fm.fileExists(atPath: path) {
            try? fm.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            return
        }
        // Tighten permissions on a pre-existing directory created with a looser umask.
        try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path)
    }

    private static func pruneOldFiles(fm: FileManager) {
        let limit = Config.shared.maxHistoryCount
        guard limit > 0 else { return }
        guard let files = try? fm.contentsOfDirectory(atPath: directoryURL.path) else { return }
        let txtFiles = files.filter { $0.hasSuffix(".txt") }.sorted(by: >)
        guard txtFiles.count > limit else { return }
        for name in txtFiles[limit...] {
            try? fm.removeItem(at: directoryURL.appendingPathComponent(name))
        }
    }
}
