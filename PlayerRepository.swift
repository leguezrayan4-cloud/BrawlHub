import Foundation

struct PlayerSnapshot {
    let profile: PlayerProfile
    let battles: BattleLog
}

// Cache local du profil et de l'historique d'un joueur.
// Au lieu de tout recharger à chaque ouverture, on demande d'abord au serveur
// « est-ce que ça a changé ? ». Si non, on affiche le cache.
@MainActor
final class PlayerRepository {
    static let shared = PlayerRepository()

    private let client = ServerClient()
    private let fm = FileManager.default

    private var directory: URL {
        let base = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("player", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func load(tag: String) async throws -> PlayerSnapshot {
        let clean = normalize(tag)
        let stored = UserDefaults.standard.integer(forKey: versionKey(clean))

        // 1. Cache présent : petite requête de vérification
        if stored > 0, let cached = readCache(clean) {
            if let state = try? await client.playerState(tag: clean, since: stored), !state.changed {
                return cached
            }
        }

        // 2. Pas de cache, ou données changées : téléchargement complet
        do {
            let profileData = try await client.rawPlayer(tag: clean)
            let battlesData = try await client.rawBattlelog(tag: clean)
            try? profileData.write(to: fileURL(clean, "profile"))
            try? battlesData.write(to: fileURL(clean, "battles"))
            UserDefaults.standard.set(versionOf(profileData), forKey: versionKey(clean))
            return try decode(profileData, battlesData)
        } catch {
            // Hors ligne ou serveur éteint : on garde ce qu'on avait
            if let cached = readCache(clean) { return cached }
            throw error
        }
    }

    // MARK: - Privé

    private func readCache(_ tag: String) -> PlayerSnapshot? {
        guard let p = try? Data(contentsOf: fileURL(tag, "profile")),
              let b = try? Data(contentsOf: fileURL(tag, "battles")) else { return nil }
        return try? decode(p, b)
    }

    private func decode(_ profileData: Data, _ battlesData: Data) throws -> PlayerSnapshot {
        let profile = try JSONDecoder().decode(PlayerProfile.self, from: profileData)
        let battles = try JSONDecoder().decode(BattleLog.self, from: battlesData)
        return PlayerSnapshot(profile: profile, battles: battles)
    }

    private func versionOf(_ data: Data) -> Int {
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (json?["_version"] as? Int) ?? 1
    }

    private func fileURL(_ tag: String, _ kind: String) -> URL {
        directory.appendingPathComponent("\(tag)-\(kind).json")
    }

    private func versionKey(_ tag: String) -> String {
        "player.version.\(tag)"
    }

    private func normalize(_ tag: String) -> String {
        tag.uppercased().replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
    }
}
