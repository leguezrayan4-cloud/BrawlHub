import Foundation

// Historique des tags de joueurs consultés (point 14)
// Stocké en UserDefaults — simple tableau de chaînes, les plus récents en premier.
enum TagHistory {
    private static let key = "tagHistory"
    private static let maxCount = 20

    static func all() -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func push(_ tag: String) {
        let clean = tag.uppercased().replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty else { return }
        var list = all().filter { $0 != clean }
        list.insert(clean, at: 0)
        UserDefaults.standard.set(Array(list.prefix(maxCount)), forKey: key)
    }

    static func remove(_ tag: String) {
        let list = all().filter { $0 != tag }
        UserDefaults.standard.set(list, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
