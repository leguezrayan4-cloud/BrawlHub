import Foundation
import UserNotifications

enum NotifKey {
    static let trophies = "notif.trophies"
    static let updates = "notif.updates"
    static let newBrawlers = "notif.newBrawlers"
}

enum Notifier {
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func send(id: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

// Vérifie les changements à l'ouverture de l'app (au plus toutes les 10 minutes).
// Une seule alerte par changement détecté, jamais une alerte par partie.
@MainActor
enum ChangeWatcher {
    private static let lastCheckKey = "watch.lastCheck"
    private static let minInterval: TimeInterval = 600

    static func checkIfDue() async {
        let last = UserDefaults.standard.double(forKey: lastCheckKey)
        guard Date().timeIntervalSince1970 - last > minInterval else { return }
        await checkAll()
    }

    static func checkAll() async {
        let defaults = UserDefaults.standard
        defaults.set(Date().timeIntervalSince1970, forKey: lastCheckKey)

        let trophiesOn = defaults.object(forKey: NotifKey.trophies) as? Bool ?? true
        let updatesOn = defaults.object(forKey: NotifKey.updates) as? Bool ?? true
        let newOn = defaults.object(forKey: NotifKey.newBrawlers) as? Bool ?? true
        let tag = (Keychain.load(key: "savedPlayerTag") ?? "")
            .uppercased()
            .replacingOccurrences(of: "#", with: "")

        // Les états sont mémorisés même si la notification est désactivée,
        // pour qu'activer une catégorie plus tard n'envoie pas l'historique d'un coup.
        if !tag.isEmpty {
            await checkTrophies(tag: tag, notify: trophiesOn)
        }
        await checkUpdates(notify: updatesOn)
        await checkNewBrawlers(notify: newOn)
    }

    private static func checkTrophies(tag: String, notify: Bool) async {
        guard let snap = try? await PlayerRepository.shared.load(tag: tag) else { return }
        let defaults = UserDefaults.standard
        let totalKey = "watch.total.\(tag)"
        let brawlersKey = "watch.brawlers.\(tag)"

        let newTotal = snap.profile.trophies
        var newBrawlers: [String: Int] = [:]
        var names: [String: String] = [:]
        for b in snap.profile.brawlerList {
            newBrawlers["\(b.id)"] = b.trophies ?? 0
            names["\(b.id)"] = b.name.capitalized
        }

        let oldTotal = defaults.object(forKey: totalKey) as? Int
        let oldBrawlers = defaults.data(forKey: brawlersKey)
            .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) } ?? [:]

        defaults.set(newTotal, forKey: totalKey)
        if let data = try? JSONEncoder().encode(newBrawlers) {
            defaults.set(data, forKey: brawlersKey)
        }

        // Premier passage : on enregistre seulement
        guard let oldTotal, oldTotal != newTotal, notify else { return }

        let delta = newTotal - oldTotal
        var changes: [(String, Int)] = []
        for (id, trophies) in newBrawlers {
            if let before = oldBrawlers[id], before != trophies {
                changes.append((names[id] ?? "Brawler", trophies - before))
            }
        }
        changes.sort { abs($0.1) > abs($1.1) }

        let sign = delta >= 0 ? "+" : ""
        let details = changes.prefix(3).map { name, value in
            "\(name) \(value >= 0 ? "+" : "")\(value)"
        }.joined(separator: ", ")
        let body = details.isEmpty
            ? "Total : \(sign)\(delta)"
            : "Total \(sign)\(delta) · \(details)"
        Notifier.send(id: "trophies-\(tag)-\(newTotal)", title: "Trophées mis à jour", body: body)
    }

    private static func checkUpdates(notify: Bool) async {
        guard let res = try? await RealDataAPI.fetch("/updates", type: ListResponse<ServerUpdate>.self),
              let newest = res.list.first else { return }
        let identity = newest.url ?? newest.title
        let key = "watch.lastUpdate"
        let previous = UserDefaults.standard.string(forKey: key)
        UserDefaults.standard.set(identity, forKey: key)

        guard let previous, previous != identity, notify else { return }
        Notifier.send(id: "update-\(identity)", title: "Nouvelle mise à jour", body: newest.title)
    }

    private static func checkNewBrawlers(notify: Bool) async {
        guard let res = try? await RealDataAPI.fetch("/brawlers", type: ListResponse<Brawler>.self) else { return }
        let key = "watch.brawlerIds"
        let defaults = UserDefaults.standard
        let known = defaults.array(forKey: key) as? [Int]
        defaults.set(res.list.map { $0.id }, forKey: key)

        guard let known, notify else { return }
        for b in res.list where !known.contains(b.id) {
            Notifier.send(id: "brawler-\(b.id)", title: "Nouveau brawler", body: b.displayName)
        }
    }
}
