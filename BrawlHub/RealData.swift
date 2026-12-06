import Foundation

// Modèles renvoyés par le serveur BrawlHub (server.py)

struct ListResponse<T: Decodable>: Decodable {
    let list: [T]
}

struct ServerMode: Decodable, Identifiable {
    let id: Int
    let name: String
    let description: String?
    let imageUrl: String?
}

struct ServerMap: Decodable, Identifiable {
    let id: Int
    let name: String
    let imageUrl: String?
    let gameMode: String?
}

struct ServerUpdate: Decodable, Identifiable {
    let title: String
    let version: String
    let date: String
    let summary: String
    let details: [String]
    let url: String?
    var id: String { url ?? title }
}

enum RealDataError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text):
            return text
        }
    }
}

// Appels vers le serveur. Si le réseau manque, on utilise le cache disque.
enum RealDataAPI {
    static func fetch<T: Decodable>(_ path: String, type: T.Type) async throws -> T {
        do {
            let data = try await download(path)
            let value = try JSONDecoder().decode(T.self, from: data)
            CacheManager.save(data, for: path)
            return value
        } catch {
            if let cached = CacheManager.load(path),
               let value = try? JSONDecoder().decode(T.self, from: cached) {
                return value
            }
            if let known = error as? RealDataError {
                throw known
            }
            throw RealDataError.message(error.localizedDescription)
        }
    }

    private static func download(_ path: String) async throws -> Data {
        guard let url = URL(string: AppConfig.serverURL + path) else {
            throw RealDataError.message("Adresse du serveur invalide : \(AppConfig.serverURL)")
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        // Évite la page d'avertissement de ngrok
        req.setValue("true", forHTTPHeaderField: "ngrok-skip-browser-warning")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: req)
        } catch {
            throw RealDataError.message("Pas de réponse du serveur (\(error.localizedDescription))")
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let detail = json?["detail"] as? String
            throw RealDataError.message(detail ?? "Le serveur a répondu \(status) sur \(path)")
        }
        return data
    }
}

// États observés par les vues

@MainActor
final class ModesStore: ObservableObject {
    @Published var modes: [ServerMode] = []
    @Published var maps: [ServerMap] = []
    @Published var loading = false
    @Published var error: String?

    func maps(for mode: ServerMode) -> [ServerMap] {
        maps.filter { $0.gameMode == mode.name }
    }

    func load() async {
        guard !loading else { return }
        loading = true
        error = nil
        do {
            modes = try await RealDataAPI.fetch("/modes", type: ListResponse<ServerMode>.self).list
            maps = try await RealDataAPI.fetch("/maps", type: ListResponse<ServerMap>.self).list
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        loading = false
    }
}

@MainActor
final class UpdatesStore: ObservableObject {
    @Published var updates: [ServerUpdate] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        guard !loading else { return }
        loading = true
        error = nil
        do {
            let raw = try await RealDataAPI.fetch("/updates", type: ListResponse<ServerUpdate>.self).list
            // Dédupliquer par identifiant pour éviter les doublons en cas de rechargement
            var seen = Set<String>()
            updates = raw.filter { seen.insert($0.id).inserted }
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        loading = false
    }
}
