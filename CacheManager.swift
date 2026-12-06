import Foundation

// Cache disque des réponses du serveur, pour fonctionner hors ligne.
enum CacheManager {
    private static var root: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("api", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func file(_ path: String) -> URL {
        let safe = path.map { $0.isLetter || $0.isNumber ? String($0) : "_" }.joined()
        return root.appendingPathComponent(safe + ".json")
    }

    static func save(_ data: Data, for path: String) {
        try? data.write(to: file(path))
    }

    static func load(_ path: String) -> Data? {
        try? Data(contentsOf: file(path))
    }

    static func lastUpdated(_ path: String) -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: file(path).path)
        return attributes?[.modificationDate] as? Date
    }

    // Vide le cache des données et des profils joueurs
    static func clearAll() {
        try? FileManager.default.removeItem(at: root)
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        try? FileManager.default.removeItem(at: base.appendingPathComponent("player", isDirectory: true))
    }
}
