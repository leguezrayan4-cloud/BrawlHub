import Foundation

// Brawlers favoris, stockés sur l'appareil
enum Favorites {
    static let key = "favoriteBrawlers"

    static func parse(_ raw: String) -> Set<Int> {
        Set(raw.split(separator: ",").compactMap { Int($0) })
    }

    static func toggle(_ id: Int) {
        var ids = parse(UserDefaults.standard.string(forKey: key) ?? "")
        if ids.contains(id) {
            ids.remove(id)
        } else {
            ids.insert(id)
        }
        UserDefaults.standard.set(ids.map { String($0) }.joined(separator: ","), forKey: key)
    }
}
